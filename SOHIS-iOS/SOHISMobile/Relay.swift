import SwiftUI
import CryptoKit
import Security
import Foundation

struct Pairing: Codable {
    let base: URL
    let master: Data
    let pin: String?
    init(link: String) throws {
        guard var c=URLComponents(string: link.trimmingCharacters(in:.whitespacesAndNewlines)), c.scheme=="https", c.host != nil, c.user==nil, c.password==nil, c.query==nil, c.path=="/" || c.path.isEmpty, let f=c.fragment else { throw MobileError.invalidLink }; let parts=f.split(separator:"&",omittingEmptySubsequences:false); guard (1...2).contains(parts.count),parts[0].hasPrefix("k="),let m=Data(base64URL:String(parts[0].dropFirst(2))),m.count==32 else {throw MobileError.invalidLink}; if parts.count==2 {let v=String(parts[1]);guard v.range(of:"^p=[0-9a-f]{64}$",options:.regularExpression) != nil else{throw MobileError.invalidLink};pin=String(v.dropFirst(2))}else{pin=nil}
        c.fragment=nil; c.path=""; guard let u=c.url else {throw MobileError.invalidLink}; base=u; master=m
    }
}
extension Data {
    init?(base64URL:String) { var s=base64URL.replacingOccurrences(of:"-",with:"+").replacingOccurrences(of:"_",with:"/"); s+=String(repeating:"=",count:(4-s.count%4)%4); self.init(base64Encoded:s) }
    var base64URL:String {base64EncodedString().replacingOccurrences(of:"+",with:"-").replacingOccurrences(of:"/",with:"_").replacingOccurrences(of:"=",with:"")}
}
enum MobileError: LocalizedError {
    case invalidLink, keychain(OSStatus), unpaired, http(Int), badResponse, noSnapshot
    var errorDescription:String? {switch self {case .invalidLink:return "Wklej tajny link HTTPS z parowania SOHIS.";case .keychain(let code):return "Nie udało się zapisać klucza (\(code)).";case .unpaired:return "Najpierw sparuj telefon."; case .http(let code):return "Węzeł SOHIS: HTTP \(code).";case .badResponse:return "Nieprawidłowa odpowiedź węzła.";case .noSnapshot:return "Węzeł czeka na pierwszą synchronizację komputera."}}
}
enum KeyStore {
    static let service="pl.sohis.mobile.pairing"
    static var query:[String:Any] {[kSecClass as String:kSecClassGenericPassword,kSecAttrService as String:service,kSecAttrAccount as String:"device"]}
    static func read()->Pairing? {var q=query;q[kSecReturnData as String]=true;q[kSecMatchLimit as String]=kSecMatchLimitOne;var out:CFTypeRef?;guard SecItemCopyMatching(q as CFDictionary,&out)==errSecSuccess,let d=out as? Data else{return nil};return try? JSONDecoder().decode(Pairing.self,from:d)}
    static func save(_ p:Pairing)throws {let d=try JSONEncoder().encode(p);let status=SecItemUpdate(query as CFDictionary,[kSecValueData as String:d] as CFDictionary);if status==errSecItemNotFound {var q=query;q[kSecValueData as String]=d;q[kSecAttrAccessible as String]=kSecAttrAccessibleWhenUnlockedThisDeviceOnly;let add=SecItemAdd(q as CFDictionary,nil);guard add==errSecSuccess else{throw MobileError.keychain(add)}} else if status != errSecSuccess{throw MobileError.keychain(status)}}
    static func erase(){SecItemDelete(query as CFDictionary)}
}
struct NodeProfile: Codable, Identifiable {
    var id: UUID
    var name: String
    var pairing: Pairing
}
enum ProfileVault {
    static var q:[String:Any] { [kSecClass as String:kSecClassGenericPassword,kSecAttrService as String:KeyStore.service,kSecAttrAccount as String:"profiles-v2"] }
    static func load()->[NodeProfile] {
        var query=q;query[kSecReturnData as String]=true;query[kSecMatchLimit as String]=kSecMatchLimitOne;var out:CFTypeRef?
        let status=SecItemCopyMatching(query as CFDictionary,&out)
        if status==errSecSuccess,let d=out as? Data,let profiles=try? JSONDecoder().decode([NodeProfile].self,from:d){return profiles}
        if let old=KeyStore.read(){let items=[NodeProfile(id:UUID(),name:"Dotychczasowe połączenie",pairing:old)];try? save(items);return items}
        return []
    }
    static func save(_ items:[NodeProfile]) throws {
        let data=try JSONEncoder().encode(items)
        let status=SecItemUpdate(q as CFDictionary,[kSecValueData as String:data] as CFDictionary)
        if status==errSecItemNotFound{var query=q;query[kSecValueData as String]=data;query[kSecAttrAccessible as String]=kSecAttrAccessibleWhenUnlockedThisDeviceOnly;let e=SecItemAdd(query as CFDictionary,nil);guard e==errSecSuccess else{throw MobileError.keychain(e)}}
        else if status != errSecSuccess{throw MobileError.keychain(status)}
    }
}
struct TaskItem: Codable, Identifiable { let id:String; let title:String; let when:String?; let late:Bool? }
struct Issue: Codable { let what:String; let `do`:String? }
struct PhoneTurn: Codable {let who:String;let text:String}
struct Snapshot: Codable { let at:Int64; let lead:String?; let why:String?; let leadId:String?; let next:[TaskItem]?; let issues:[Issue]?; let status:String?; let phoneHistory:[String]?;let conversation:[PhoneTurn]? }
struct Envelope: Codable {let seq:Int64;let box:String}
struct Message: Codable {let kind:String;let text:String?;let task:String?;let at:Int64}
struct Inbox: Codable {let id:String;let box:String}
final class NoRedirect: NSObject, URLSessionTaskDelegate, @unchecked Sendable {
    let pin:String?
    init(pin:String?=nil){self.pin=pin}
    func urlSession(_ session:URLSession,didReceive challenge:URLAuthenticationChallenge,completionHandler:@escaping(URLSession.AuthChallengeDisposition,URLCredential?)->Void){
        guard let pin=pin,challenge.protectionSpace.authenticationMethod==NSURLAuthenticationMethodServerTrust else{completionHandler(.performDefaultHandling,nil);return}
        guard let trust=challenge.protectionSpace.serverTrust,let chain=SecTrustCopyCertificateChain(trust) as? [SecCertificate],let leaf=chain.first else{completionHandler(.cancelAuthenticationChallenge,nil);return}
        let hash=SHA256.hash(data:SecCertificateCopyData(leaf) as Data).map{String(format:"%02x",$0)}.joined()
        guard hash==pin else{completionHandler(.cancelAuthenticationChallenge,nil);return}
        completionHandler(.useCredential,URLCredential(trust:trust))
    }
    func urlSession(_ session:URLSession, task:URLSessionTask, willPerformHTTPRedirection response:HTTPURLResponse, newRequest request:URLRequest, completionHandler:@escaping (URLRequest?)->Void){completionHandler(nil)}
}
struct Relay {
    let pairing:Pairing
    private static let http=URLSession(configuration:.ephemeral,delegate:NoRedirect(),delegateQueue:nil)
    func derive(_ part:String)->SymmetricKey { HKDF<SHA256>.deriveKey(inputKeyMaterial:SymmetricKey(data:pairing.master),salt:Data(repeating:0,count:32),info:Data("sohis/v1/\(part)".utf8),outputByteCount:32) }
    var token:String{derive("phone").withUnsafeBytes{Data($0).base64URL}}
    func seal<T:Encodable>(_ item:T,about:String)throws->String{let box=try AES.GCM.seal(JSONEncoder().encode(item),using:derive("box"),authenticating:Data(about.utf8));guard let data=box.combined else{throw MobileError.badResponse};return data.base64URL}
    func unseal<T:Decodable>(_ type:T.Type,box:String,about:String)throws->T{guard let d=Data(base64URL:box) else{throw MobileError.badResponse};let sealed=try AES.GCM.SealedBox(combined:d);return try JSONDecoder().decode(type,from:AES.GCM.open(sealed,using:derive("box"),authenticating:Data(about.utf8)))}
    func call(_ route:String,method:String="GET",body:Data?=nil)async throws->Data{let u=pairing.base.appendingPathComponent("v1").appendingPathComponent(route);var req=URLRequest(url:u);req.httpMethod=method;req.timeoutInterval=15;req.setValue("Bearer \(token)",forHTTPHeaderField:"Authorization");req.setValue("application/json",forHTTPHeaderField:"Content-Type");req.httpBody=body;let session=pairing.pin == nil ? Self.http : URLSession(configuration:.ephemeral,delegate:NoRedirect(pin:pairing.pin),delegateQueue:nil);defer{if pairing.pin != nil{session.finishTasksAndInvalidate()}};let(d,r)=try await session.data(for:req);guard let h=r as? HTTPURLResponse else{throw MobileError.badResponse};if h.statusCode==404 && route=="snapshot"{throw MobileError.noSnapshot};guard (200..<300).contains(h.statusCode)else{throw MobileError.http(h.statusCode)};guard d.count<1_048_576 else{throw MobileError.badResponse};return d}
    func remote<T:Decodable>(_ type:T.Type,route:String,text:String?=nil,task:String?=nil)async throws->T{
        guard pairing.pin != nil else{throw MobileError.unpaired};var body:Data?=nil
        if let text {let id=UUID().uuidString.lowercased();let message=Message(kind:route,text:text,task:task,at:Int64(Date().timeIntervalSince1970*1000));body=try JSONEncoder().encode(Inbox(id:id,box:try seal(message,about:"inbox:"+id)))}
        let data=try await call(route,method:body==nil ? "GET":"POST",body:body);let e=try JSONDecoder().decode(Envelope.self,from:data);return try unseal(type,box:e.box,about:"remote:\(e.seq)")
    }
    func snapshot()async throws->Snapshot{let d=try await call("snapshot");let e=try JSONDecoder().decode(Envelope.self,from:d);return try unseal(Snapshot.self,box:e.box,about:"snapshot:\(e.seq)")}
    func send(kind:String,text:String?=nil,task:String?=nil)async throws{let id=UUID().uuidString.lowercased();let message=Message(kind:kind,text:text,task:task,at:Int64(Date().timeIntervalSince1970*1000));let body=Inbox(id:id,box:try seal(message,about:"inbox:"+id));_ = try await call(kind == "file-chunk" ? "file-chunk" : "inbox",method:"POST",body:JSONEncoder().encode(body))}
}
@MainActor final class MobileModel: ObservableObject {
    @Published var profiles=ProfileVault.load(); @Published var activeID:UUID?; @Published var pairing:Pairing?; @Published var snapshot:Snapshot?; @Published var notice=""; @Published var busy=false; @Published var reachable=false
    private var epoch=UUID()
    init(){let saved=UserDefaults.standard.string(forKey:"sohis.active.profile").flatMap{UUID(uuidString:$0)};if let selected=profiles.first(where:{$0.id==saved}) ?? profiles.first {activeID=selected.id;pairing=selected.pairing}}
    func select(_ id:UUID){guard !busy,let selected=profiles.first(where:{$0.id==id})else{return};epoch=UUID();activeID=id;pairing=selected.pairing;snapshot=nil;reachable=false;UserDefaults.standard.set(id.uuidString,forKey:"sohis.active.profile");notice="Przełączono profil. Sprawdzam połączenie…";Task{await refresh()}}
    var isPaired:Bool{pairing != nil}; var direct:Bool{pairing?.pin != nil}
    var age:String{guard let at=snapshot?.at else{return "Brak synchronizacji"};let s=max(0,Int(Date().timeIntervalSince1970-Double(at)/1000));return s<60 ? "\(s) s temu" : "\(s/60) min temu"}
    var fresh:Bool{guard let at=snapshot?.at else{return false};return abs(Date().timeIntervalSince1970-Double(at)/1000)<120}
    func pair(_ link:String,name:String="")async {guard !busy else{return};do{
        let p=try Pairing(link:link);let title=name.trimmingCharacters(in:.whitespacesAndNewlines)
        let item=NodeProfile(id:UUID(),name:title.isEmpty ? (p.base.host ?? "Węzeł") : title,pairing:p)
        var updated=profiles;updated.append(item);try ProfileVault.save(updated);profiles=updated;select(item.id)
    }catch{notice=error.localizedDescription}}
    func disconnect(){guard !busy,let id=activeID else{return};do{let updated=profiles.filter{$0.id != id};try ProfileVault.save(updated);profiles=updated;epoch=UUID();activeID=nil;pairing=nil;snapshot=nil;reachable=false;UserDefaults.standard.removeObject(forKey:"sohis.active.profile");notice="Rozłączono wybrany profil. Pozostałe profile zachowano.";if let next=updated.first{select(next.id)}}catch{notice=error.localizedDescription}}
    func refresh()async {guard let p=pairing,!busy else{return};let current=epoch;busy=true;defer{busy=false};do{let result=try await Relay(pairing:p).snapshot();guard current==epoch else{return};snapshot=result;reachable=true;notice="Stan odświeżony."}catch{guard current==epoch else{return};reachable=false;notice=error.localizedDescription}}
    func sendFile(_ url:URL)async {guard let p=pairing,direct,!busy else{return};let access=url.startAccessingSecurityScopedResource();defer{if access{url.stopAccessingSecurityScopedResource()}};busy=true;defer{busy=false};do{let values=try url.resourceValues(forKeys:[.fileSizeKey]);guard let size=values.fileSize,size>=0,size<=268435456 else{notice="Limit pliku: 256 MiB.";return};let reader=try FileHandle(forReadingFrom:url);defer{try? reader.close()};let relay=Relay(pairing:p);let id=UUID().uuidString;var index=0,total=0
        while true {let data=try reader.read(upToCount:524288) ?? Data();total+=data.count;guard total<=268435456 else{notice="Limit pliku: 256 MiB.";return};let final=data.isEmpty;let meta=try JSONSerialization.data(withJSONObject:["id":id,"name":url.lastPathComponent,"index":index,"final":final]);try await relay.send(kind:"file-chunk",text:data.base64EncodedString(),task:String(decoding:meta,as:UTF8.self));notice="Przesłano \(total/1024) KiB";index+=1;if final{break}}
        notice="Plik zapisany na komputerze."}catch{notice=error.localizedDescription}}
    func send(_ kind:String,text:String?=nil,task:String?=nil)async {guard let p=pairing,!busy else{return};if let text=text, text.isEmpty || text.count>300 {notice="Wpisz od 1 do 300 znaków.";return};let current=epoch;busy=true;defer{busy=false};do{try await Relay(pairing:p).send(kind:kind,text:text,task:task);guard current==epoch else{return};reachable=true;notice="Wysłano do skrzynki. Oczekuje na odbiór przez komputer."}catch{guard current==epoch else{return};notice=error.localizedDescription;reachable=false}}
}
