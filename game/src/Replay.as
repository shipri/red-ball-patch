package
{
   /**
    * A run, as the ball's path.
    *
    * Recording positions rather than keypresses means a replay plays back even
    * when the physics would step differently on another machine: what is
    * watched is what happened.  A position is taken every few frames and
    * written as "x,y", joined by ";", so a two minute run is a few kilobytes.
    *
    * While a replay is being watched, Replay holds the path and CustomLevel
    * puts the ball on it every frame instead of letting the player move it.
    */
   public class Replay
   {
      /** One sample every this many frames: ten a second at 30fps. */
      public static const EVERY:int = 3;

      /** Frames between samples, counted by the level that records. */
      public static var tick:int = 0;

      /** The run being recorded: a flat list of x, y, x, y ... */
      public static var samples:Array = [];

      /** The run being watched, and where in it we are. */
      public static var watching:Array = [];
      public static var at:int = 0;

      /** Whose run it is, for the label. */
      public static var watchingName:String = "";
      public static var watchingTime:int = 0;

      public static function startRecording() : void
      {
         samples = [];
         tick = 0;
      }

      public static function sample(param1:Number, param2:Number) : void
      {
         tick++;
         if(tick % EVERY != 0)
         {
            return;
         }
         samples.push(Math.round(param1));
         samples.push(Math.round(param2));
      }

      public static function encoded() : String
      {
         var parts:Array = [];
         var i:int = 0;
         while(i + 1 < samples.length)
         {
            parts.push(int(samples[i]) + "," + int(samples[i + 1]));
            i += 2;
         }
         return parts.join(";");
      }

      /** "x,y;x,y;..." into a flat list; null when it is not that. */
      public static function decode(param1:String) : Array
      {
         if(param1 == null || param1.length == 0)
         {
            return null;
         }
         var out:Array = [];
         var parts:Array = param1.split(";");
         var i:int = 0;
         while(i < parts.length)
         {
            var pair:String = parts[i];
            i++;
            if(pair.length == 0)
            {
               continue;
            }
            var xy:Array = pair.split(",");
            if(xy.length < 2)
            {
               continue;
            }
            var x:Number = Number(xy[0]);
            var y:Number = Number(xy[1]);
            if(isNaN(x) || isNaN(y))
            {
               continue;
            }
            out.push(x);
            out.push(y);
         }
         return out.length >= 2 ? out : null;
      }

      public static function startWatching(param1:Array, param2:String, param3:int) : void
      {
         watching = param1;
         at = 0;
         watchingName = param2;
         watchingTime = param3;
      }

      public static function stopWatching() : void
      {
         watching = [];
         at = 0;
         watchingName = "";
         watchingTime = 0;
      }

      public static function isWatching() : Boolean
      {
         return watching != null && watching.length >= 2;
      }

      /** The ball's place this frame, or null once the run has been shown. */
      public static function next() : Array
      {
         if(!isWatching())
         {
            return null;
         }
         var i:int = at * 2;
         at++;
         if(i + 1 >= watching.length)
         {
            return null;
         }
         return [Number(watching[i]),Number(watching[i + 1])];
      }

      /** Where the run ended: the ball rests there once the path is spent. */
      public static function last() : Array
      {
         if(!isWatching())
         {
            return null;
         }
         var n:int = watching.length;
         return [Number(watching[n - 2]),Number(watching[n - 1])];
      }

      /** "0:08.412" for a time in milliseconds. */
      public static function clock(param1:int) : String
      {
         if(param1 < 0)
         {
            param1 = 0;
         }
         var minutes:int = int(param1 / 60000);
         var seconds:int = int(param1 / 1000) % 60;
         var millis:int = param1 % 1000;
         var s:String = String(seconds);
         if(s.length < 2)
         {
            s = "0" + s;
         }
         var m:String = String(millis);
         while(m.length < 3)
         {
            m = "0" + m;
         }
         return minutes + ":" + s + "." + m;
      }
   }
}
