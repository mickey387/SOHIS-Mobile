package pl.sohis.mobile;
import android.app.*;import android.content.*;import android.graphics.*;import android.os.*;import android.view.*;import android.widget.*;import android.net.Uri;import org.json.*;import java.io.*;
final class RemoteDesk{
 static RemoteDesk active; final MainActivity a; String profile; TextView status; ImageView image; LinearLayout files; Handler timer=new Handler(Looper.getMainLooper()); boolean visible,working,clicks,paused; String token="",pending=""; int imageW,imageH; long expected; 
 RemoteDesk(MainActivity a){this.a=a;}
 void show(){if(!Link.direct(a)){a.status.setText("Wymagany profil bezpośredni Windows.");return;}active=this;profile=Link.active(a);LinearLayout l=new LinearLayout(a);l.setOrientation(1);l.setPadding(a.dp(12),a.dp(12),a.dp(12),a.dp(12));ScrollView scroll=new ScrollView(a);scroll.addView(l);a.label(l,"Na Windowsie: Konta → Telefon → Pokaż połączone urządzenia → Udostępnij ekran i pliki. Sesja trwa do 5 min.",14,a.muted);status=a.label(l,"Oczekiwanie na zgodę",15,a.ink);image=new ImageView(a);image.setAdjustViewBounds(true);image.setScaleType(ImageView.ScaleType.FIT_CENTER);l.addView(image,new LinearLayout.LayoutParams(-1,a.dp(230)));image.setOnTouchListener((v,e)->{if(e.getAction()!=MotionEvent.ACTION_UP||!clicks||working||token.isEmpty()||imageW<=0)return true;float scale=Math.min((float)image.getWidth()/imageW,(float)image.getHeight()/imageH);float x=(e.getX()-(image.getWidth()-imageW*scale)/2)/(imageW*scale),y=(e.getY()-(image.getHeight()-imageH*scale)/2)/(imageH*scale);if(x<0||x>=1||y<0||y>=1)return true;paused=true;String t=token;new AlertDialog.Builder(a).setTitle("Kliknąć na komputerze?").setMessage("Pojedyncze kliknięcie we wskazanym miejscu.").setPositiveButton("Kliknij",(d,w)->{paused=false;click(t,x,y);}).setNegativeButton("Anuluj",(d,w)->paused=false).setOnCancelListener(d->paused=false).show();return true;});
 a.button(l,"Odśwież ekran",this::refresh);a.button(l,"Wyślij tekst ze schowka na komputer",()->clip(true));a.button(l,"Kopiuj tekst udostępniony na komputerze",()->clip(false));a.button(l,"Pokaż pliki udostępnione",this::list);files=new LinearLayout(a);files.setOrientation(1);l.addView(files);AlertDialog dialog=new AlertDialog.Builder(a).setTitle("SOHIS / Pulpit zdalny").setView(scroll).setNegativeButton("Zamknij",null).create();dialog.setOnDismissListener(d->{visible=false;timer.removeCallbacksAndMessages(null);image.setImageDrawable(null);token="";});visible=true;dialog.show();timer.post(poll);}
 final Runnable poll=new Runnable(){public void run(){if(!visible)return;if(!paused)refresh();timer.postDelayed(this,3000);}};
 boolean valid(){return visible&&profile.equals(Link.active(a));}
 void refresh(){if(working||!valid())return;working=true;new Thread(()->{try{JSONObject r=Link.remote(a,"screen",null,null);byte[] b=android.util.Base64.decode(r.getString("image"),android.util.Base64.DEFAULT);Bitmap bitmap=BitmapFactory.decodeByteArray(b,0,b.length);if(bitmap==null)throw new IOException();a.runOnUiThread(()->{working=false;if(!valid())return;imageW=bitmap.getWidth();imageH=bitmap.getHeight();image.setImageBitmap(bitmap);token=r.optString("token");clicks=r.optBoolean("clicks");status.setText("Sesja aktywna: "+r.optInt("seconds")+" s • "+(clicks?"kliknięcia dozwolone":"tylko podgląd"));});}catch(Exception e){a.runOnUiThread(()->{working=false;if(valid()){image.setImageDrawable(null);token="";clicks=false;status.setText("Brak dostępu do ekranu. Włącz sesję na Windowsie.");}});}}).start();}
 void click(String t,float x,float y){if(working||!valid())return;working=true;new Thread(()->{try{Link.remote(a,"screen-click",new JSONObject().put("x",x).put("y",y).toString(),t);a.runOnUiThread(()->{working=false;token="";refresh();});}catch(Exception e){a.runOnUiThread(()->{working=false;status.setText("Kliknięcie odrzucone. Odśwież ekran.");});}}).start();}
 void clip(boolean send){
  if(!valid())return;
  ClipboardManager cb=(ClipboardManager)a.getSystemService(Context.CLIPBOARD_SERVICE);
  String value="";
  if(send){
   ClipData data=cb.getPrimaryClip();
   if(data==null||data.getItemCount()==0||data.getItemAt(0).getText()==null){notice("Najpierw skopiuj tekst.");return;}
   value=data.getItemAt(0).getText().toString();
   if(value.length()==0||value.length()>4096){notice("Wybierz od 1 do 4096 znaków.");return;}
  }
  final String msg=value;
  Runnable run=()->{if(!valid())return;new Thread(()->{
   try{
    if(!valid())return;JSONObject r=Link.remote(a,"clip",msg,null);
    a.runOnUiThread(()->{
     if(!valid())return;
     if(send){notice("Tekst gotowy do odebrania w SOHIS na Windows.");return;}
     String t=r.optString("text","");
     if(t.isEmpty()){notice("Najpierw wyślij tekst z okna udostępniania na Windows.");return;}
     cb.setPrimaryClip(ClipData.newPlainText("SOHIS",t));notice("Skopiowano tekst z komputera.");
    });
   }catch(Exception e){a.runOnUiThread(()->{if(valid())notice("Sprawdź sesję i wersję SOHIS na Windowsie (0.34 lub nowsza).");});}
  }).start();};
  if(send)new AlertDialog.Builder(a).setTitle("Udostępnić tekst komputerowi?").setMessage("Liczba znaków – "+msg.length()+". Nie przesyłaj haseł.").setNegativeButton("Anuluj",null).setPositiveButton("Wyślij",(d,w)->run.run()).show();else run.run();
 }
 void notice(String t){Toast.makeText(a,t,Toast.LENGTH_LONG).show();}
 void list(){if(!valid())return;new Thread(()->{try{JSONArray array=Link.remote(a,"shared",null,null).getJSONArray("files");a.runOnUiThread(()->{if(!valid())return;files.removeAllViews();if(array.length()==0)a.label(files,"Folder udostępniania jest pusty.",14,a.muted);for(int i=0;i<array.length();i++){JSONObject f=array.optJSONObject(i);if(f==null)continue;String name=f.optString("name");long size=f.optLong("size");a.button(files,name+" ("+size/1024+" KiB)",()->{pending=name;expected=size;Intent intent=new Intent(Intent.ACTION_CREATE_DOCUMENT).setType("application/octet-stream").addCategory(Intent.CATEGORY_OPENABLE).putExtra(Intent.EXTRA_TITLE,name);a.startActivityForResult(intent,44);});}});}catch(Exception e){a.runOnUiThread(()->status.setText("Brak zgody na dostęp do plików."));}}).start();}
 static void save(MainActivity a,Uri uri){RemoteDesk d=active;if(d==null||uri==null||d.pending.isEmpty()||!d.valid())return;String name=d.pending;long expected=d.expected;d.pending="";d.paused=true;new Thread(()->{try(OutputStream out=a.getContentResolver().openOutputStream(uri,"w")){if(out==null)throw new IOException();long offset=0;boolean done=false;while(!done){if(!d.valid())throw new IOException();JSONObject r=Link.remote(a,"shared-chunk",Long.toString(offset),name);if(r.getLong("size")!=expected)throw new IOException();byte[] b=android.util.Base64.decode(r.getString("data"),android.util.Base64.DEFAULT);if(offset+b.length>expected||b.length==0&&!r.optBoolean("final"))throw new IOException();out.write(b);offset+=b.length;done=r.optBoolean("final");}if(offset!=expected)throw new IOException();a.runOnUiThread(()->d.status.setText("Plik pobrany."));}catch(Exception e){a.runOnUiThread(()->d.status.setText("Pobieranie przerwane; niepełny plik może pozostać."));}finally{d.paused=false;}}).start();}
}
