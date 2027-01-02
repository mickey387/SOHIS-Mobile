import SwiftUI
import VisionKit
import UIKit
import AVFoundation
import UniformTypeIdentifiers
import PhotosUI
import Vision
import Security
import EventKit
import UserNotifications
import AppIntents

@main struct SOHISMobileApp: App {var body:some Scene{WindowGroup{HomeView().preferredColorScheme(.dark)}}}
struct HomeView: View {
    @StateObject private var model=MobileModel(); @Environment(\.scenePhase) private var phase
    @State private var showFile=false; @State private var speech=AVSpeechSynthesizer(); @State private var showPair=false; @State private var showScanner=false; @State private var showDisconnect=false; @State private var nodeName=""; @State private var link=""; @State private var text=""; @State private var kind="task"; @State private var tab=0
    let cyan=Color(red:0.29,green:0.82,blue:1);let navy=Color(red:0.033,green:0.071,blue:0.13)
    var body:some View {
        TabView(selection:$tab){
            NavigationStack{ScrollView{VStack(alignment:.leading,spacing:18){hero;statusCard;deviceCard;controls;compose;taskList}.padding(20)}.background(navy).navigationTitle("SOHIS").toolbar{ToolbarItem(placement:.topBarTrailing){Button{Task{await model.refresh()}}label:{Image(systemName:"arrow.clockwise")}.disabled(!model.isPaired||model.busy)}}}.tabItem{Label("Kokpit",systemImage:"circle.hexagongrid.fill")}.tag(0)
            NavigationStack{ScrollView{VStack(alignment:.leading,spacing:12){Text("Rozmowa zsynchronizowana").font(.headline);if let thread=model.snapshot?.conversation{ForEach(Array(thread.reversed().enumerated()),id:\.offset){_,turn in VStack(alignment:.leading){Text(turn.who=="owner" ? "TY":"SOHIS").font(.caption.bold()).foregroundStyle(cyan);Text(turn.text)}.frame(maxWidth:.infinity,alignment:.leading).padding(10)}};Text("Potwierdzenia z komputera").font(.headline);if let h=model.snapshot?.phoneHistory,!h.isEmpty{ForEach(Array(h.enumerated()),id:\.offset){_,line in Text(line).frame(maxWidth:.infinity,alignment:.leading).padding(14).background(.white.opacity(0.06),in:RoundedRectangle(cornerRadius:12))}}else{Text("Nie ma jeszcze potwierdzeń.").foregroundStyle(.secondary)}}.padding(20)}.background(navy).navigationTitle("Aktywność")}.tabItem{Label("Historia",systemImage:"clock.arrow.circlepath")}.tag(1)
            NavigationStack{Form{Section("Połączenie"){ForEach(model.profiles){p in Button{model.select(p.id)}label:{HStack{VStack(alignment:.leading){Text(p.name);Text(p.pairing.base.host ?? "").font(.caption).foregroundStyle(.secondary)};Spacer();if p.id==model.activeID{Image(systemName:"checkmark.circle.fill").foregroundStyle(cyan)}}}.disabled(model.busy)};Text("Połącz bezpośrednio przez Wi-Fi / VPN lub dodaj własny Raspberry Pi / NAS. Każdy profil ma własny klucz.").font(.footnote);Button("Dodaj komputer lub węzeł"){link="";nodeName="";showPair=true}.disabled(model.busy);if DataScannerViewController.isSupported && DataScannerViewController.isAvailable{Button("Skanuj kod QR"){showScanner=true}.disabled(model.busy)};Button("Rozłącz lokalnie",role:.destructive){showDisconnect=true}.disabled(!model.isPaired||model.busy)};Section("Prywatność"){Text("Połączenie HTTPS i szyfrowanie AES-GCM. Klucz w Keychain. Aplikacja nie odczytuje powiadomień innych aplikacji iOS.").font(.footnote)};Section("Wersja"){Text("SOHIS Mobile 0.34.0 · iOS")}}.navigationTitle("Połączenie")}.tabItem{Label("Połączenie",systemImage:"link")}.tag(2)
            NavigationStack{IntelligenceView(model:model).navigationTitle("Inteligencja")}.tabItem{Label("Inteligencja",systemImage:"sparkles")}.tag(3)
            NavigationStack{RemoteDeskView(model:model).navigationTitle("Pulpit zdalny")}.tabItem{Label("Pulpit",systemImage:"desktopcomputer")}.tag(4)
        }.tint(cyan).sheet(isPresented:$showPair){NavigationStack{VStack(alignment:.leading,spacing:18){Text("Wklej pełny link z kodu QR SOHIS. Obsługuje połączenie bezpośrednie i węzeł. Zachowaj link w tajemnicy.");TextField("Nazwa profilu (np. Raspberry Pi / NAS)",text:$nodeName).textInputAutocapitalization(.words).textFieldStyle(.roundedBorder);SecureField("https://…/#k=…",text:$link).textContentType(.URL).textInputAutocapitalization(.never).autocorrectionDisabled().padding().background(.white.opacity(0.07),in:RoundedRectangle(cornerRadius:12));Button("Zapisz parowanie"){let x=link;link="";showPair=false;Task{await model.pair(x,name:nodeName)}}.buttonStyle(.borderedProminent).disabled(link.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty);Spacer()}.padding(24).navigationTitle("Parowanie").toolbar{ToolbarItem(placement:.cancellationAction){Button("Anuluj"){link="";showPair=false}}}}}.sheet(isPresented:$showScanner){Scanner{code in showScanner=false;Task{await model.pair(code)}}.ignoresSafeArea()}.confirmationDialog("Rozłączyć ten iPhone?",isPresented:$showDisconnect,titleVisibility:.visible){Button("Rozłącz",role:.destructive){model.disconnect()}}message:{Text("Aby unieważnić klucz także po stronie komputera, rozłącz telefon w SOHIS.")}
        .fileImporter(isPresented:$showFile,allowedContentTypes:[.item],allowsMultipleSelection:false){result in if case .success(let urls)=result,let first=urls.first{Task{await model.sendFile(first)}}}
        .task(id:phase){guard phase == .active else{return};while !Task.isCancelled{await model.refresh();try? await Task.sleep(nanoseconds:15_000_000_000)}}
    }
    var hero:some View {HStack(spacing:18){HUDEye(tint:cyan).frame(width:140,height:140);VStack(alignment:.leading,spacing:8){Text("OSOBISTY ASYSTENT").font(.caption2.weight(.semibold)).tracking(1.2).foregroundStyle(cyan);Text("Kokpit SOHIS").font(.title2.bold());Text(model.isPaired ? model.pairing?.base.host ?? "Sparowany" : "Połącz iPhone z komputerem").font(.caption).foregroundStyle(.secondary)}}.frame(maxWidth:.infinity,alignment:.leading).padding(18).background(.white.opacity(0.045),in:HUDFrame())}
    var statusCard:some View {VStack(alignment:.leading,spacing:10){HStack{Circle().fill(model.fresh&&model.reachable ? .green:.orange).frame(width:8);Text(!model.isPaired ? "Nie sparowano":model.fresh&&model.reachable ? "Komputer aktywny":"Oczekiwanie / brak aktualnych danych").font(.subheadline.bold());Spacer();if model.busy{ProgressView()}};Text(model.snapshot?.status.map{"AI: \($0)"} ?? "AI: brak danych").font(.caption).foregroundStyle(.secondary);Text(model.age).font(.caption).foregroundStyle(.secondary);if !model.notice.isEmpty{Text(model.notice).font(.footnote).foregroundStyle(cyan)};if !model.isPaired{Button("Sparuj iPhone"){showPair=true}.buttonStyle(.borderedProminent)}}.padding(16).frame(maxWidth:.infinity,alignment:.leading).background(.white.opacity(0.06),in:HUDFrame())}
        var deviceStatus:String {let level=UIDevice.current.batteryLevel;let size=(try? FileManager.default.attributesOfFileSystem(forPath:NSHomeDirectory())[.systemFreeSize] as? NSNumber)?.doubleValue ?? 0;return "Bateria: "+(level<0 ? "brak danych":"\(Int(level*100))%")+" • Wolne: \(String(format:"%.1f",size/1e9)) GB"}
    var deviceCard:some View {VStack(alignment:.leading,spacing:10){Text("Mój telefon").font(.headline);Text(deviceStatus).font(.subheadline);Button("Wyślij stan telefonu"){Task{await model.send("device",text:deviceStatus)}}.disabled(!model.direct || model.busy);Button("Wyślij plik lub film (256 MiB)"){showFile=true}.disabled(!model.direct || model.busy);Button("Przeczytaj ostatnią odpowiedź"){if let text=model.snapshot?.phoneHistory?.first{let u=AVSpeechUtterance(string:text);u.voice=AVSpeechSynthesisVoice(language:"pl-PL");speech.speak(u)}};Text("Dyktowanie: użyj mikrofonu klawiatury w polu rozmowy.").font(.caption).foregroundStyle(.secondary)}.padding(16).frame(maxWidth:.infinity,alignment:.leading).background(.white.opacity(0.06),in:HUDFrame()).onAppear{UIDevice.current.isBatteryMonitoringEnabled=true}}
    var controls:some View {VStack(alignment:.leading,spacing:10){Text("Sterowanie").font(.headline);Button("Studio prezentacji PC"){kind="chat";text="Przygotuj prezentację "}.disabled(!model.direct);Button("Pokaż prezentację na PC"){Task{await model.send("chat",text:"pokaż prezentację")}}.disabled(!model.direct);Button("Zrzut ekranu PC (sesja zdalna)"){tab=4}.disabled(!model.direct);Button{Task{await model.send("control",text:"stop")}}label:{Label("Przerwij wypowiedź",systemImage:"stop.circle.fill").frame(maxWidth:.infinity).padding(.vertical,8)}.buttonStyle(.borderedProminent).tint(.red);HStack{control("Ciszej","speaker.minus","quiet");control("Głośniej","speaker.plus","louder");control("Status","waveform.path.ecg","status")}}.disabled(!model.isPaired||model.busy)}
    func control(_ title:String,_ icon:String,_ cmd:String)->some View {Button{Task{await model.send("control",text:cmd)}}label:{VStack(spacing:8){Image(systemName:icon).font(.title2);Text(title).font(.caption.bold())}.frame(maxWidth:.infinity).padding(.vertical,10)}.buttonStyle(.bordered)}
    var compose:some View {VStack(alignment:.leading,spacing:12){Text("Wyślij do SOHIS").font(.headline);Picker("Typ",selection:$kind){if model.direct{Text("Rozmowa").tag("chat")};Text("Zadanie").tag("task");Text("Notatka").tag("note");Text("Powiadomienie").tag("notification")}.pickerStyle(.segmented);TextEditor(text:$text).frame(minHeight:82).scrollContentBackground(.hidden).padding(6).background(.white.opacity(0.07),in:RoundedRectangle(cornerRadius:10));HStack{Text("\(text.count)/300").font(.caption).foregroundStyle(.secondary);Spacer();Button("Wyślij"){let value=text.trimmingCharacters(in:.whitespacesAndNewlines);Task{await model.send(kind,text:value)}}.buttonStyle(.borderedProminent).disabled(text.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty||text.count>300)}}.disabled(!model.isPaired||model.busy)}
    var taskList:some View {VStack(alignment:.leading,spacing:12){Text("Plan dnia").font(.headline);if let s=model.snapshot{Text(s.lead ?? "Brak zadania").font(.title3.bold());Text(s.why ?? "").foregroundStyle(.secondary);if let id=s.leadId{done(id)};ForEach(s.next ?? []){t in HStack{VStack(alignment:.leading){Text(t.title);Text(t.when ?? "").font(.caption).foregroundStyle(.secondary)};Spacer();done(t.id)}.padding(.vertical,6)};ForEach(Array((s.issues ?? []).enumerated()),id:\.offset){_,x in Label(x.what,systemImage:"exclamationmark.triangle").font(.footnote).foregroundStyle(.orange)}}else{Text("Po synchronizacji tutaj zobaczysz zadania.").foregroundStyle(.secondary)}}.frame(maxWidth:.infinity,alignment:.leading).padding(16).background(.white.opacity(0.05),in:HUDFrame())}
    func done(_ id:String)->some View{Button("Gotowe"){Task{await model.send("done",task:id)}}.buttonStyle(.bordered).disabled(model.busy || !model.isPaired)}
}
struct Scanner:UIViewControllerRepresentable {
    let onCode:(String)->Void
    func makeCoordinator()->Coordinator{Coordinator(onCode)}
    func makeUIViewController(context:Context)->DataScannerViewController{let v=DataScannerViewController(recognizedDataTypes:[.barcode(symbologies:[.qr])],qualityLevel:.balanced,recognizesMultipleItems:false,isHighFrameRateTrackingEnabled:false,isPinchToZoomEnabled:true,isGuidanceEnabled:true,isHighlightingEnabled:true);v.delegate=context.coordinator;try? v.startScanning();return v}
    func updateUIViewController(_ controller:DataScannerViewController,context:Context){}
    static func dismantleUIViewController(_ controller:DataScannerViewController,coordinator:Coordinator){controller.stopScanning()}
    final class Coordinator:NSObject,DataScannerViewControllerDelegate{let onCode:(String)->Void;var sent=false;init(_ onCode:@escaping(String)->Void){self.onCode=onCode};func dataScanner(_ scanner:DataScannerViewController,didAdd addedItems:[RecognizedItem],allItems:[RecognizedItem]){guard !sent else{return};for item in addedItems{if case .barcode(let b)=item,let value=b.payloadStringValue{sent=true;scanner.stopScanning();onCode(value);break}}}}
}

struct HUDFrame: Shape {
    func path(in r:CGRect)->Path{let d:CGFloat=13;var p=Path();p.move(to:CGPoint(x:d,y:0));p.addLine(to:CGPoint(x:r.width-d,y:0));p.addLine(to:CGPoint(x:r.width,y:d));p.addLine(to:CGPoint(x:r.width,y:r.height-d));p.addLine(to:CGPoint(x:r.width-d,y:r.height));p.addLine(to:CGPoint(x:d,y:r.height));p.addLine(to:CGPoint(x:0,y:r.height-d));p.addLine(to:CGPoint(x:0,y:d));p.closeSubpath();return p}
}
struct HUDEye:View {
    let tint:Color
    @Environment(\.accessibilityReduceMotion) var reduced
    var body:some View {
        TimelineView(.animation(minimumInterval:1.0/20,paused:reduced)){timeline in
            let angle=timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy:20)*18
            ZStack{
                Circle().fill(RadialGradient(colors:[.black,Color(red:0.03,green:0.13,blue:0.29),.black],center:.center,startRadius:5,endRadius:70))
                ForEach(0..<5){i in Circle().stroke(tint.opacity(0.78-Double(i)*0.09),style:StrokeStyle(lineWidth:i==0 ? 2:1.5,dash:i%2==0 ? [4,4]:[18,12])).padding(CGFloat(i*10+4)).rotationEffect(.degrees(reduced ? 0 : angle*Double(i%2==0 ? 1 : -1))).shadow(color:tint.opacity(0.7),radius:3)}
                ForEach(0..<48){i in Rectangle().fill(tint.opacity(i%4==0 ? 0.9:0.3)).frame(width:1,height:8).offset(y:-34).rotationEffect(.degrees(Double(i)*7.5))}
                Circle().stroke(tint,lineWidth:3).frame(width:42,height:42).shadow(color:tint,radius:8)
                Circle().fill(.black).frame(width:23,height:23).overlay(Circle().fill(.white).frame(width:4,height:4).offset(x:-4,y:-4))
            }.overlay(Circle().stroke(tint.opacity(0.9),lineWidth:1)).shadow(color:tint.opacity(0.4),radius:10)
        }
    }
}
private enum AIKey {
 static var q:[String:Any]{[kSecClass as String:kSecClassGenericPassword,kSecAttrService as String:"pl.sohis.ai",kSecAttrAccount as String:"openai"]}
 static func read()->String{var x=q;x[kSecReturnData as String]=true;x[kSecMatchLimit as String]=kSecMatchLimitOne;var out:CFTypeRef?;guard SecItemCopyMatching(x as CFDictionary,&out)==errSecSuccess,let d=out as? Data else{return ""};return String(decoding:d,as:UTF8.self)}
 static func save(_ value:String)->Bool {SecItemDelete(q as CFDictionary);if value.isEmpty{return true};var x=q;x[kSecValueData as String]=Data(value.utf8);x[kSecAttrAccessible as String]=kSecAttrAccessibleWhenUnlockedThisDeviceOnly;return SecItemAdd(x as CFDictionary,nil)==errSecSuccess}
}
struct IntelligenceView:View {
 @ObservedObject var model:MobileModel
 @State private var key=""; @AppStorage("ai.model") private var aiModel="gpt-4o-mini"
 @State private var question="";@State private var output="";@State private var picture:UIImage?;@State private var photo:PhotosPickerItem?;@State private var messages:[[String:String]]=[];@State private var busy=false;@State private var speech=AVSpeechSynthesizer();@State private var reminderDate=Date().addingTimeInterval(3600)
 var body:some View {
 Form{
  Section("Rozmowa online"){
   Text("Działa także przy wyłączonym komputerze. Własny klucz OpenAI API; użycie może być płatne. Pytanie oraz wybrane zdjęcie są wysyłane do API wyłącznie po kliknięciu Wyślij.").font(.caption)
   SecureField("Klucz API",text:$key).textInputAutocapitalization(.never).autocorrectionDisabled()
   Button("Zapisz lub usuń klucz"){output=AIKey.save(key.trimmingCharacters(in:.whitespacesAndNewlines)) ? "Zmieniono klucz." : "Błąd zapisu klucza.";key=""}
   TextField("Model",text:$aiModel).autocorrectionDisabled().textInputAutocapitalization(.never)
   TextField("Pytanie lub polecenie",text:$question,axis:.vertical).lineLimit(2...5)
   PhotosPicker(selection:$photo,matching:.images){Label("Wybierz zdjęcie lub zrzut ekranu",systemImage:"photo")}
   if let picture {Image(uiImage:picture).resizable().scaledToFit().frame(maxHeight:150);Button("Odczytaj tekst lokalnie (OCR)"){ocr(picture)};Button("Usuń zdjęcie"){self.picture=nil;photo=nil}}
   Button("Wyślij do AI"){Task{await ask()}}.disabled(busy || question.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty)
   if busy{ProgressView("Analizuję…")}
   if !output.isEmpty{Text(output).textSelection(.enabled)}
   Button("Przeczytaj odpowiedź"){let u=AVSpeechUtterance(string:output);u.voice=AVSpeechSynthesisVoice(language:"pl-PL");speech.speak(u)}.disabled(output.isEmpty)
   Button("Przerwij mówienie"){speech.stopSpeaking(at:.immediate)}
   Button("Wyślij do pamięci komputera (300 znaków)"){Task{await model.send("note",text:String(output.prefix(300)))}}.disabled(output.isEmpty || !model.direct || model.busy)
   Button("Nowa rozmowa"){messages=[];output="";photo=nil;picture=nil}.disabled(busy)
  }
  Section("Przypomnienia i kalendarz"){
   DatePicker("Termin",selection:$reminderDate,in:Date()...)
   Button("Ustaw przypomnienie"){Task{await remind()}}.disabled(question.isEmpty)
   Button("Dodaj wydarzenie do kalendarza"){Task{await event()}}.disabled(question.isEmpty)
  }
 }
 .onChange(of:photo){_,item in Task{if let data=try? await item?.loadTransferable(type:Data.self),let image=UIImage(data:data){picture=image}}}
 }
 func ocr(_ image:UIImage){guard let cg=image.cgImage else{output="Nie udało się odczytać obrazu.";return};let req=VNRecognizeTextRequest();req.recognitionLevel = .accurate;req.usesLanguageCorrection=true;do{try VNImageRequestHandler(cgImage:cg,options:[:]).perform([req]);output=(req.results ?? []).compactMap{$0.topCandidates(1).first?.string}.joined(separator:"\n");if output.isEmpty{output="Nie rozpoznano tekstu."}}catch{output="Błąd OCR."}}
 func ask()async {let token=AIKey.read();guard !token.isEmpty else{output="Najpierw zapisz klucz API.";return};busy=true;defer{busy=false};let q=question;do{
  var msg:[[String:Any]]=[["role":"system","content":"Jesteś SOHIS. Odpowiadaj po polsku, konkretnie."]];for item in messages.suffix(12){msg.append(item)};var content:Any=q
  if let picture {let ratio=min(1,1600/max(picture.size.width,picture.size.height));let size=CGSize(width:picture.size.width*ratio,height:picture.size.height*ratio);let resized=UIGraphicsImageRenderer(size:size).image{_ in picture.draw(in:CGRect(origin:.zero,size:size))};if let jpg=resized.jpegData(compressionQuality:0.8){content=[["type":"text","text":q],["type":"image_url","image_url":["url":"data:image/jpeg;base64,"+jpg.base64EncodedString()]]] as [[String:Any]]}}
  msg.append(["role":"user","content":content]);var req=URLRequest(url:URL(string:"https://api.openai.com/v1/chat/completions")!);req.httpMethod="POST";req.timeoutInterval=60;req.setValue("Bearer "+token,forHTTPHeaderField:"Authorization");req.setValue("application/json",forHTTPHeaderField:"Content-Type");req.httpBody=try JSONSerialization.data(withJSONObject:["model":aiModel,"messages":msg]);let session=URLSession(configuration:.ephemeral,delegate:NoRedirect(),delegateQueue:nil);defer{session.finishTasksAndInvalidate()};let (data,response)=try await session.data(for:req);guard let h=response as? HTTPURLResponse,h.statusCode==200 else{output="Błąd API: HTTP \((response as? HTTPURLResponse)?.statusCode ?? 0).";return};guard let obj=try JSONSerialization.jsonObject(with:data) as? [String:Any],let choices=obj["choices"] as? [[String:Any]],let message=choices.first?["message"] as? [String:Any],let answer=message["content"] as? String else{output="Nieprawidłowa odpowiedź AI.";return};output=answer;messages.append(["role":"user","content":q]);messages.append(["role":"assistant","content":answer]);photo=nil;picture=nil
 }catch{output="Błąd połączenia z API."}}
 func remind()async {do{let center=UNUserNotificationCenter.current();guard try await center.requestAuthorization(options:[.alert,.sound]) else{output="Brak zgody na powiadomienia.";return};let c=UNMutableNotificationContent();c.title="SOHIS";c.body=question;c.sound = .default;let trigger=UNTimeIntervalNotificationTrigger(timeInterval:max(1,reminderDate.timeIntervalSinceNow),repeats:false);try await center.add(UNNotificationRequest(identifier:UUID().uuidString,content:c,trigger:trigger));output="Przypomnienie zapisane."}catch{output="Błąd przypomnienia."}}
 func event()async {do{let store=EKEventStore();guard try await store.requestWriteOnlyAccessToEvents(),let cal=store.defaultCalendarForNewEvents else{output="Brak zgody lub kalendarza.";return};let e=EKEvent(eventStore:store);e.calendar=cal;e.title=question;e.startDate=reminderDate;e.endDate=reminderDate.addingTimeInterval(3600);try store.save(e,span:.thisEvent);output="Wydarzenie zapisane."}catch{output="Nie udało się zapisać wydarzenia."}}
}
struct OpenSOHISIntent:AppIntent {static var title:LocalizedStringResource="Otwórz SOHIS";static var openAppWhenRun:Bool=true;func perform()async throws->some IntentResult{.result()}}
struct SOHISShortcuts:AppShortcutsProvider {static var appShortcuts:[AppShortcut]{AppShortcut(intent:OpenSOHISIntent(),phrases:["Otwórz \(.applicationName)"],shortTitle:"Otwórz SOHIS",systemImageName:"circle.hexagongrid.fill")}}
private struct RemoteFrame:Decodable{let image:String;let token:String;let width:Int;let height:Int;let clicks:Bool;let seconds:Int}
private struct RemoteFile:Decodable,Identifiable{let name:String;let size:Int;var id:String{name}}
private struct RemoteFiles:Decodable{let files:[RemoteFile]}
private struct RemoteChunk:Decodable{let data:String;let final:Bool;let size:Int}
private struct RemoteOK:Decodable{let ok:Bool}
private struct SharedClip: Decodable { let text:String; let ok:Bool }
struct RemoteDeskView:View {
 @State private var confirmClip=false
 @State private var clipStatus=""
 @ObservedObject var model:MobileModel
 @Environment(\.scenePhase) private var phase
 @State private var frame:RemoteFrame?;@State private var image:UIImage?;@State private var status="Włącz dostęp na Windowsie.";@State private var files:[RemoteFile]=[];@State private var selected:RemoteFile?;@State private var downloaded:URL?;@State private var busy=false;@State private var clickPending=false;@State private var clickX=0.0;@State private var clickY=0.0;@State private var clickToken=""
 var body:some View {
 ScrollView{VStack(alignment:.leading,spacing:16){
  Text("Na Windowsie otwórz Konta → Telefon → Pokaż połączone urządzenia → Udostępnij ekran i pliki. Sesja trwa do 5 minut.").font(.footnote)
  Text(status).foregroundStyle(.secondary)
  GroupBox("Schowek tekstowy") {
   VStack(alignment:.leading,spacing:12) {
    Button("Wyślij tekst ze schowka na komputer"){confirmClip=true}
    Button("Kopiuj tekst udostępniony na komputerze"){Task{await transferClip(false)}}
    if !clipStatus.isEmpty {Text(clipStatus).font(.footnote)}
   }.disabled(busy || !model.direct)
  }.confirmationDialog("Udostępnić tekst komputerowi? Nie przesyłaj haseł.",isPresented:$confirmClip,titleVisibility:.visible){
   Button("Wyślij"){Task{await transferClip(true)}}
   Button("Anuluj",role:.cancel){}
  }
  if let image,let frame {
   let ratio=CGFloat(frame.width)/CGFloat(max(frame.height,1))
   GeometryReader{geo in Image(uiImage:image).resizable().aspectRatio(contentMode:.fit).frame(width:geo.size.width,height:geo.size.height).contentShape(Rectangle()).gesture(SpatialTapGesture().onEnded{v in guard frame.clicks,!busy else{return};let x=v.location.x/geo.size.width,y=v.location.y/geo.size.height;guard x>=0,x<1,y>=0,y<1 else{return};clickX=x;clickY=y;clickToken=frame.token;clickPending=true})}.aspectRatio(ratio,contentMode:.fit)
   Text(frame.clicks ? "Dotknij miejsca, aby wysłać pojedyncze kliknięcie.":"Tryb tylko do podglądu.").font(.caption)
  }
  Button("Odśwież ekran"){Task{await refresh()}}.buttonStyle(.bordered).disabled(busy || !model.direct)
  Divider();Text("Pliki udostępnione").font(.headline);Button("Odśwież listę plików"){Task{await loadFiles()}}.buttonStyle(.bordered).disabled(busy || !model.direct)
  ForEach(files){f in Button{selected=f;Task{await download(f)}}label:{HStack{Image(systemName:"doc");Text(f.name);Spacer();Text("\(f.size/1024) KiB").font(.caption)}}.disabled(busy)}
  if let downloaded{ShareLink(item:downloaded){Label("Zapisz lub udostępnij pobrany plik",systemImage:"square.and.arrow.up")}.buttonStyle(.borderedProminent)}
 }.padding(20)}
 .confirmationDialog("Kliknąć na komputerze?",isPresented:$clickPending,titleVisibility:.visible){Button("Kliknij"){Task{await click()}};Button("Anuluj",role:.cancel){}}message:{Text("Zostanie wysłane jedno kliknięcie myszą.")}
 .task(id:model.activeID){while !Task.isCancelled{if phase == .active && !clickPending{await refresh()};try? await Task.sleep(nanoseconds:3_000_000_000)}}
 .onDisappear{image=nil;frame=nil;files=[]}
 }
 func refresh()async{guard !busy,let p=model.pairing,model.direct else{return};let current=model.activeID;busy=true;defer{busy=false};do{let f=try await Relay(pairing:p).remote(RemoteFrame.self,route:"screen");guard current==model.activeID,!Task.isCancelled,phase == .active,let d=Data(base64Encoded:f.image),let img=UIImage(data:d) else{return};image=img;frame=f;status="Sesja aktywna: \(f.seconds) s"}catch{image=nil;frame=nil;status="Brak dostępu do ekranu. Włącz sesję na Windowsie."}}
 func click()async{guard !busy,let p=model.pairing,model.direct else{return};busy=true;defer{busy=false};do{let data=try JSONSerialization.data(withJSONObject:["x":clickX,"y":clickY]);_ = try await Relay(pairing:p).remote(RemoteOK.self,route:"screen-click",text:String(decoding:data,as:UTF8.self),task:clickToken);image=nil;frame=nil;status="Kliknięto. Odświeżam ekran."}catch{status="Kliknięcie odrzucone. Odśwież ekran."}}
 @MainActor func transferClip(_ sending:Bool) async {
  guard !busy,let p=model.pairing,model.direct,phase == .active else{return}
  let id=model.activeID
  let value=sending ? (UIPasteboard.general.string ?? "") : ""
  if sending && (value.isEmpty || value.utf16.count>4096){clipStatus="Wybierz od 1 do 4096 znaków.";return}
  busy=true
  defer{busy=false}
  do{
   let r=try await Relay(pairing:p).remote(SharedClip.self,route:"clip",text:value)
   guard model.activeID==id,phase == .active,r.ok else{return}
   if sending {clipStatus="Tekst gotowy do odebrania w SOHIS na Windows.";return}
   if r.text.isEmpty {clipStatus="Najpierw wyślij tekst z okna udostępniania na Windows.";return}
   UIPasteboard.general.setItems([["public.utf8-plain-text":r.text]],options:[.localOnly:true])
   clipStatus="Skopiowano tekst z komputera."
  }catch{clipStatus="Sprawdź sesję i wersję SOHIS na Windowsie (0.34 lub nowsza)."}
 }
 func loadFiles()async{guard !busy,let p=model.pairing,model.direct else{return};busy=true;defer{busy=false};do{let r=try await Relay(pairing:p).remote(RemoteFiles.self,route:"shared");files=r.files;status=files.isEmpty ? "Folder udostępniania jest pusty.":"Załadowano listę plików."}catch{files=[];status="Brak zgody na dostęp do plików."}}
 private func download(_ f:RemoteFile)async {guard !busy,let p=model.pairing,model.direct else{return};busy=true;defer{busy=false};downloaded=nil;let dir=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString);let url=dir.appendingPathComponent((f.name as NSString).lastPathComponent);do{try FileManager.default.createDirectory(at:dir,withIntermediateDirectories:true);guard FileManager.default.createFile(atPath:url.path,contents:nil) else{throw MobileError.badResponse};let handle=try FileHandle(forWritingTo:url);defer{try? handle.close()};var offset=0;let relay=Relay(pairing:p);while true{try Task.checkCancellation();let r=try await relay.remote(RemoteChunk.self,route:"shared-chunk",text:String(offset),task:f.name);guard r.size==f.size,let d=Data(base64Encoded:r.data),offset+d.count<=f.size,!d.isEmpty || r.final else{throw MobileError.badResponse};try handle.write(contentsOf:d);offset+=d.count;status="Pobrano \(offset/1024) KiB";if r.final{break}};guard offset==f.size else{throw MobileError.badResponse};downloaded=url;status="Plik gotowy do zapisania."}catch{try? FileManager.default.removeItem(at:dir);status="Pobieranie przerwane."}}
}