package
{
   import flash.events.Event;
   import flash.events.TimerEvent;
   import flash.net.URLLoader;
   import flash.net.URLRequest;
   import flash.utils.Timer;

   /**
    * The leaderboard, as seen from the game.
    *
    * Three calls: what the board looks like for a level, one run's replay, and
    * a run to file.  Every call answers through a callback with
    * (ok, data) and always answers -- a player with no network, a worker that
    * is asleep or a CORS mistake all come back as ok = false with a reason,
    * so a screen can say so instead of hanging.
    *
    * The URL is one constant: paste the workers.dev address here.
    */
   public class Board
   {
      /** Where the worker lives. */
      public static const URL:String = "https://redball1.meguminnnn.workers.dev";

      /**
       * Tried in order if the first cannot be reached at all: one host is a
       * name typed twice, and a wrong one should not look like a broken board.
       */
      private static const HOSTS:Array = ["https://redball1.meguminnn.workers.dev"];

      public static const TIMEOUT_MS:int = 9000;

      public static const CLIENT:String = "redball-swf";

      /** The top runs on a level: [{ id, name, time_ms }, ...] */
      public static function top(param1:String, param2:int, param3:Function) : void
      {
         var level:String = param1 == null ? "" : param1.toLowerCase();
         get("/top?level=" + encodeURIComponent(level) + "&limit=" + param2,function(param1:Boolean, param2:Object):void
         {
            var runs:Array = param1 && param2 != null && param2.runs is Array ? param2.runs as Array : [];
            param3(param1,runs,param2 == null ? null : String(param2.error == null ? "" : param2.error));
         });
      }

      /** One run, replay and all: { level, name, time_ms, replay } */
      public static function run(param1:int, param2:Function) : void
      {
         getReplay(param1,param2);
      }

      private static function getReplay(param1:int, param2:Function) : void
      {
         var ask:Function = param2;
         var id:int = param1;
         get("/replay?id=" + id,function(param1:Boolean, param2:Object):void
         {
            ask(param1,param2);
         });
      }

      /**
       * File a run.  data: { id, rank }
       *
       * The run carries the code of the map it was made on as well as the ID
       * of the board it belongs to, and the board refuses a run whose code is
       * not the code that ID publishes.  That is what stops a run on one map
       * turning up on another map's board: the two can no longer disagree.
       */
      public static function submit(param1:String, param2:String, param3:String, param4:int, param5:int, param6:String, param7:int, param8:Function) : void
      {
         var body:Object = {
            "level":String(param1).toLowerCase(),
            "code":String(param2),
            "name":param3,
            "time_ms":param4,
            "deaths":param5,
            "replay":param6,
            "client":CLIENT,
            "token":Profile.token(),
            "sample_ms":param7
         };
         post("/submit",Json.stringify(body),param8);
      }

      /** Take back every run this player filed on one level. */
      public static function wipe(param1:String, param2:String, param3:Function) : void
      {
         var body:Object = {
            "level":String(param1).toLowerCase(),
            "token":Profile.token(),
            "name":param2 == null ? "" : param2
         };
         post("/wipe",Json.stringify(body),param3);
      }

      /** The address the game is talking to, for a screen to show. */
      public static function hostName() : String
      {
         var h:String = URL;
         if(h.indexOf("://") >= 0)
         {
            h = h.substr(h.indexOf("://") + 3);
         }
         while(h.length > 0 && h.charAt(h.length - 1) == "/")
         {
            h = h.substr(0,h.length - 1);
         }
         return h;
      }

      /** A plain GET on the worker, for the other things it answers. */
      public static function fetch(param1:String, param2:Function) : void
      {
         get(param1,param2);
      }

      /** A plain POST of JSON text on the worker. */
      public static function send2(param1:String, param2:String, param3:Function) : void
      {
         post(param1,param2,param3);
      }

      private static function get(param1:String, param2:Function) : void
      {
         send(param1,false,null,param2);
      }

      private static function post(param1:String, param2:String, param3:Function) : void
      {
         send(param1,true,param2,param3);
      }

      /**
       * One request, over each host in turn if the first cannot be reached.
       * The callback takes (ok, object); object is whatever the worker
       * answered, or { error } when there was no answer at all.
       */
      private static function send(param1:String, param2:Boolean, param3:String, param4:Function) : void
      {
         var hosts:Array = [URL];
         var i:int = 0;
         while(i < HOSTS.length)
         {
            hosts.push(HOSTS[i]);
            i++;
         }
         attempt(hosts,0,param1,param2,param3,param4);
      }

      private static function attempt(param1:Array, param2:int, param3:String, param4:Boolean, param5:String, param6:Function) : void
      {
         var loader:* = null;
         var done:Boolean = false;
         var timer:Timer = null;

         var finish:Function = function(param1:Boolean, param2:Object):void
         {
            if(done)
            {
               return;
            }
            done = true;
            if(timer != null)
            {
               try
               {
                  timer.stop();
               }
               catch(e:Error)
               {
               }
            }
            if(loader != null)
            {
               try
               {
                  loader.close();
               }
               catch(e2:Error)
               {
               }
               loader.removeEventListener("complete",onLoad);
               loader.removeEventListener("ioError",onFail);
               loader.removeEventListener("securityError",onFail);
            }
            param6(param1,param2);
         };

         /** Nowhere answered: try the next host, or give up. */
         var unreachable:Function = function():void
         {
            if(done)
            {
               return;
            }
            done = true;
            if(timer != null)
            {
               try
               {
                  timer.stop();
               }
               catch(e:Error)
               {
               }
            }
            if(loader != null)
            {
               try
               {
                  loader.close();
               }
               catch(e2:Error)
               {
               }
            }
            if(param2 + 1 < param1.length)
            {
               attempt(param1,param2 + 1,param3,param4,param5,param6);
               return;
            }
            param6(false,{"error":"could not reach the board"});
         };

         var onLoad:Function = function(param1:Event):void
         {
            var text:String = "";
            try
            {
               text = String(loader.data);
            }
            catch(e:Error)
            {
               text = "";
            }
            var parsed:* = null;
            try
            {
               parsed = Json.parse(text);
            }
            catch(e3:Error)
            {
               parsed = null;
            }
            if(parsed == null || !(parsed is Object))
            {
               finish(false,{"error":"the board answered something odd"});
               return;
            }
            if(parsed.ok == false)
            {
               finish(false,parsed);
               return;
            }
            finish(true,parsed);
         };

         var onFail:Function = function(param1:Event):void
         {
            unreachable();
         };

         try
         {
            var request:* = new URLRequest(param1[param2] + param3);
            request.method = param4 ? "POST" : "GET";
            if(param4)
            {
               request.data = param5 == null ? "" : param5;
               request.contentType = "application/json";
            }
            loader = new URLLoader();
            loader.dataFormat = "text";
            loader.addEventListener("complete",onLoad);
            loader.addEventListener("ioError",onFail);
            loader.addEventListener("securityError",onFail);
            loader.load(request);

            timer = new Timer(TIMEOUT_MS,1);
            timer.addEventListener(TimerEvent.TIMER,function(param1:TimerEvent):void
            {
               unreachable();
            });
            timer.start();
         }
         catch(e:Error)
         {
            unreachable();
         }
      }
   }
}
