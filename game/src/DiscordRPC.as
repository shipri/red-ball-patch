package
{
   import flash.display.DisplayObject;
   import flash.events.Event;
   import flash.events.IOErrorEvent;
   import flash.events.ProgressEvent;
   import flash.events.SecurityErrorEvent;
   import flash.events.TimerEvent;
   import flash.net.Socket;
   import flash.utils.ByteArray;
   import flash.utils.Timer;

   /**
    * Discord rich presence over the desktop client's local RPC server.
    *
    * The client listens on 127.0.0.1:6463..6472 and speaks WebSocket, which
    * is the one transport a bare SWF can reach: a browser offers no named
    * pipes, and a socket is all Flash has.  So this is a small WebSocket
    * client (handshake, text frames, ping/pong) with the RPC protocol on top:
    * a handshake frame, then SET_ACTIVITY whenever the presence changes.
    *
    * Everything is best effort and silent: no UI, no errors, and if the
    * client is not running, or the app id is not registered, or the origin is
    * not allowed for it, nothing happens at all and the game plays as usual.
    */
   public class DiscordRPC
   {
      /** The Discord application's id (its "client id"), set at build time. */
      public static var clientId:String = "";

      /** The Origin the client checks against the app's registered RPC origins. */
      public static var origin:String = ClientConfig.rpcOrigin;

      private static var _instance:DiscordRPC;

      private var sock:Socket;
      private var connected:Boolean = false;
      private var handshook:Boolean = false;
      private var rx:ByteArray = new ByteArray();
      private var handshakeSent:Boolean = false;
      private var tries:int = 0;
      private var port:int = 6463;
      private var retry:Timer;
      private var activity:String = null;
      private var sentActivity:String = null;
      private var closed:Boolean = false;
      
      private var ready:Boolean = false;
      private var nonce:int = 1;

      public function DiscordRPC()
      {
         this.retry = new Timer(15000, 1);
         this.retry.addEventListener(TimerEvent.TIMER, this.onRetry);
      }

      public static function get instance():DiscordRPC
      {
         if(_instance == null)
         {
            _instance = new DiscordRPC();
         }
         return _instance;
      }

      /**
       * Start looking for the client, and keep looking now and then.  `root`
       * is the game clip, used only to pick up a `discord_id` flashvar.
       */
      public static function start(root:DisplayObject = null) : void
      {
         if(clientId.length > 4)
         {
            instance.open();
            return;
         }
         var id:String = ClientConfig.applicationId;
         try
         {
            if(root != null && root.loaderInfo != null && root.loaderInfo.parameters != null)
            {
               var v:Object = root.loaderInfo.parameters.discord_id;
               if(v != null && String(v).length > 4)
               {
                  id = String(v);
               }
            }
         }
         catch(e:Error)
         {
         }
         if(id == null || id.length < 5)
         {
            return;
         }
         clientId = id;
         instance.open();
      }

      /**
       * Set the presence: `details` is the first line (the level), `state`
       * the second (deaths and the like), `startStamp` a unix time in
       * seconds to show as elapsed, `image` an asset key.
       */
      public static function setActivity(details:String, state:String, startStamp:Number, image:String = null) : void
      {
         instance.composeActivity(details, state, startStamp, image);
      }

      /** Take the presence down, as the game closes or returns to the menu. */
      public static function clear() : void
      {
         instance.activity = null;
         instance.push();
      }

      private function usable() : Boolean
      {
         return this.sock != null && this.handshook && this.ready && !this.closed;
      }

      private function open() : void
      {
         if(this.sock != null || this.closed)
         {
            return;
         }
         this.sock = new Socket();
         this.sock.addEventListener(Event.CONNECT, this.onConnect);
         this.sock.addEventListener(ProgressEvent.SOCKET_DATA, this.onData);
         this.sock.addEventListener(Event.CLOSE, this.onClose);
         this.sock.addEventListener(IOErrorEvent.IO_ERROR, this.onFail);
         this.sock.addEventListener(SecurityErrorEvent.SECURITY_ERROR, this.onFail);
         try
         {
            this.sock.connect("127.0.0.1", this.port);
         }
         catch(e:Error)
         {
            this.onFail(null);
         }
      }

      private function onRetry(param1:TimerEvent) : void
      {
         if(this.closed)
         {
            return;
         }
         this.port = 6463 + (this.tries++ % 10);
         this.sock = null;
         this.open();
      }

      private function onConnect(param1:Event) : void
      {
         var key:String = this.makeKey();
         var req:String = "GET /?v=1&client_id=" + clientId + "&encoding=json HTTP/1.1\r\n";
         req += "Host: 127.0.0.1:" + this.port + "\r\n";
         req += "Upgrade: websocket\r\nConnection: Upgrade\r\n";
         req += "Sec-WebSocket-Key: " + key + "\r\n";
         req += "Sec-WebSocket-Version: 13\r\n";
         req += "Origin: " + origin + "\r\n\r\n";
         this.connected = true;
         this.send(req);
      }

      private function onFail(param1:Event) : void
      {
         this.handshook = false;
         this.ready = false;
         this.connected = false;
         this.sock = null;
         if(!this.closed)
         {
            this.retry.reset();
            this.retry.start();
         }
      }

      private function onClose(param1:Event) : void
      {
         this.onFail(param1);
      }

      private function onData(param1:ProgressEvent) : void
      {
         if(this.sock == null)
         {
            return;
         }
         try
         {
            this.sock.readBytes(this.rx, this.rx.length);
         }
         catch(e:Error)
         {
            return;
         }
         if(!this.handshook)
         {
            var text:String = this.rx.toString();
            var at:int = text.indexOf("\r\n\r\n");
            if(at < 0)
            {
               return;
            }
            if(text.indexOf("101") < 0)
            {
               this.onFail(null);
               return;
            }
            var rest:ByteArray = new ByteArray();
            rest.writeUTFBytes(text.substr(at + 4));
            this.rx = rest;
            this.handshook = true;
            this.sendFrame("{\"v\":1,\"client_id\":\"" + clientId + "\"}");
         }
         this.readFrames();
      }

      private function readFrames() : void
      {
         while(this.rx.length >= 2)
         {
            var b0:int = this.rx[0];
            var b1:int = this.rx[1];
            var masked:Boolean = (b1 & 0x80) != 0;
            var len:int = b1 & 0x7F;
            var p:int = 2;
            if(len == 126)
            {
               if(this.rx.length < 4)
               {
                  return;
               }
               len = (this.rx[2] << 8) | this.rx[3];
               p = 4;
            }
            else if(len == 127)
            {
               if(this.rx.length < 10)
               {
                  return;
               }
               var hi:uint = (this.rx[2] << 24) | (this.rx[3] << 16) | (this.rx[4] << 8) | this.rx[5];
               var lo:uint = (this.rx[6] << 24) | (this.rx[7] << 16) | (this.rx[8] << 8) | this.rx[9];
               len = hi * 4294967296 + lo;
               p = 10;
            }
            var mask:ByteArray = new ByteArray();
            if(masked)
            {
               if(this.rx.length < p + 4)
               {
                  return;
               }
               mask.writeBytes(this.rx, p, 4);
               p += 4;
            }
            if(this.rx.length < p + len)
            {
               return;
            }
            var payload:ByteArray = new ByteArray();
            payload.writeBytes(this.rx, p, len);
            if(masked)
            {
               var i:int = 0;
               while(i < len)
               {
                  payload[i] = payload[i] ^ mask[i % 4];
                  i++;
               }
            }
            var op:int = b0 & 0x0F;
            var tail:ByteArray = new ByteArray();
            if(this.rx.length > p + len)
            {
               tail.writeBytes(this.rx, p + len, this.rx.length - (p + len));
            }
            this.rx = tail;
            this.frame(op, payload);
         }
      }

      private function frame(op:int, payload:ByteArray) : void
      {
         if(op == 9)
         {
            this.rawFrame(10, payload);
            return;
         }
         if(op == 1)
         {
            var text:String = payload.toString();
            if(text.indexOf("\"evt\":\"READY\"") >= 0 || text.indexOf("\"evt\": \"READY\"") >= 0)
            {
               this.ready = true;
               this.sentActivity = null;
               this.push();
            }
         }
         else if(op == 8)
         {
            this.onFail(null);
         }
      }

      private function composeActivity(details:String, state:String, startStamp:Number, image:String) : void
      {
         var a:String = "{\"details\":\"" + this.escape(details) + "\"";
         if(state != null && state.length > 0)
         {
            a += ",\"state\":\"" + this.escape(state) + "\"";
         }
         if(!isNaN(startStamp) && startStamp > 0)
         {
            a += ",\"timestamps\":{\"start\":" + Math.round(startStamp) + "}";
         }
         if(image != null)
         {
            a += ",\"assets\":{\"large_image\":\"" + image + "\",\"large_text\":\"Red Ball - Tournament Edition\"}";
         }
         a += ",\"instance\":true}";
         this.activity = a;
         this.push();
      }

      private function push() : void
      {
         if(!this.usable())
         {
            return;
         }
         if(this.activity == this.sentActivity && this.activity != null)
         {
            return;
         }
         if(this.activity == null && this.sentActivity == null)
         {
            return;
         }
         this.sentActivity = this.activity;
         var cmd:String;
         if(this.activity == null)
         {
            cmd = "{\"cmd\":\"SET_ACTIVITY\",\"args\":{},\"nonce\":\"" + this.nonceId() + "\"}";
         }
         else
         {
            cmd = "{\"cmd\":\"SET_ACTIVITY\",\"args\":{\"activity\":" + this.activity + "},\"nonce\":\"" + this.nonceId() + "\"}";
         }
         this.sendFrame(cmd);
      }

      private function nonceId() : String
      {
         return (this.nonce++).toString(16) + "-" + Math.floor(Math.random() * 4294967295).toString(16);
      }

      private function escape(param1:String) : String
      {
         if(param1 == null)
         {
            return "";
         }
         var out:String = "";
         var i:int = 0;
         while(i < param1.length)
         {
            var c:String = param1.charAt(i);
            var code:int = param1.charCodeAt(i);
            if(c == "\"" || c == "\\")
            {
               out += "\\" + c;
            }
            else if(code < 32)
            {
               out += " ";
            }
            else
            {
               out += c;
            }
            i++;
         }
         return out;
      }

      private function sendFrame(text:String) : void
      {
         var bytes:ByteArray = new ByteArray();
         bytes.writeUTFBytes(text);
         this.rawFrame(1, bytes);
      }

      private function rawFrame(op:int, payload:ByteArray) : void
      {
         if(this.sock == null || !this.connected)
         {
            return;
         }
         var out:ByteArray = new ByteArray();
         out.writeByte(0x80 | op);
         var len:int = payload.length;
         if(len < 126)
         {
            out.writeByte(0x80 | len);
         }
         else if(len < 65536)
         {
            out.writeByte(0x80 | 126);
            out.writeByte((len >> 8) & 0xFF);
            out.writeByte(len & 0xFF);
         }
         else
         {
            out.writeByte(0x80 | 127);
            var i:int = 7;
            while(i >= 0)
            {
               out.writeByte(i >= 4 ? 0 : (len >> (8 * (3 - i))) & 0xFF);
               i--;
            }
         }
         var mask:ByteArray = new ByteArray();
         var k:int = 0;
         while(k < 4)
         {
            var m:int = Math.floor(Math.random() * 256);
            mask.writeByte(m);
            out.writeByte(m);
            k++;
         }
         var j:int = 0;
         while(j < len)
         {
            out.writeByte(payload[j] ^ mask[j % 4]);
            j++;
         }
         try
         {
            this.sock.writeBytes(out);
            this.sock.flush();
         }
         catch(e:Error)
         {
            this.onFail(null);
         }
      }

      private function send(text:String) : void
      {
         if(this.sock == null)
         {
            return;
         }
         try
         {
            this.sock.writeUTFBytes(text);
            this.sock.flush();
         }
         catch(e:Error)
         {
            this.onFail(null);
         }
      }

      private function makeKey() : String
      {
         var bytes:ByteArray = new ByteArray();
         var i:int = 0;
         while(i < 16)
         {
            bytes.writeByte(Math.floor(Math.random() * 256));
            i++;
         }
         return base64(bytes);
      }

      private static const ALPHABET:String = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";

      private static function base64(param1:ByteArray) : String
      {
         var out:String = "";
         var i:int = 0;
         var n:int = param1.length;
         while(i + 2 < n)
         {
            var a:int = param1[i];
            var b:int = param1[i + 1];
            var c:int = param1[i + 2];
            out += ALPHABET.charAt(a >> 2);
            out += ALPHABET.charAt((a & 3) << 4 | b >> 4);
            out += ALPHABET.charAt((b & 15) << 2 | c >> 6);
            out += ALPHABET.charAt(c & 63);
            i += 3;
         }
         if(n - i == 1)
         {
            var x:int = param1[i];
            out += ALPHABET.charAt(x >> 2);
            out += ALPHABET.charAt((x & 3) << 4);
            out += "==";
         }
         else if(n - i == 2)
         {
            var y:int = param1[i];
            var z:int = param1[i + 1];
            out += ALPHABET.charAt(y >> 2);
            out += ALPHABET.charAt((y & 3) << 4 | z >> 4);
            out += ALPHABET.charAt((z & 15) << 2);
            out += "=";
         }
         return out;
      }
   }
}
