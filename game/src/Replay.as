package
{
   /**
    * A run, as the things that moved.
    *
    * Recording positions rather than keypresses means a replay plays back even
    * when the physics would step differently on another machine: what is
    * watched is what happened.  A sample is the ball's place and then the
    * place of every part that travels a track, all in world pixels, written as
    * "x,y" pairs inside one ";"-separated sample:
    *
    *     ballx,bally; partx,party, partx,party; ...
    *
    * so a replay of a level whose platforms were being stood on shows the
    * platforms exactly where the run left them, not where a fresh start would
    * have them.  A long run is still only tens of kilobytes, and when a level
    * has enough parts to make that tight, samples are thinned rather than
    * dropped.
    *
    * While a replay is being watched, CustomLevel puts the ball and every part
    * on the recorded path each frame instead of letting the world run.
    */
   public class Replay
   {
      /** One sample every this many frames: ten a second at 30fps. */
      public static const EVERY:int = 3;

      /** Keep the text under what the board accepts (80 KB) with room to spare. */
      public static const LIMIT:int = 60000;

      /** Numbers in one sample: the ball, then two per moving part. */
      public static var width:int = 2;

      /** Frames between samples, doubled when the text gets long. */
      public static var every:int = EVERY;

      /** Frames counted towards the next sample. */
      public static var tick:int = 0;

      /** The run being recorded, flat: `width` numbers per sample. */
      public static var samples:Array = [];

      /** The run being watched, flat, and where in it we are. */
      public static var watching:Array = [];
      public static var watchWidth:int = 2;
      public static var at:int = 0;

      /** Whose run it is, for the label. */
      public static var watchingName:String = "";
      public static var watchingTime:int = 0;

      public static function startRecording(param1:int) : void
      {
         width = 2 + 2 * (param1 < 0 ? 0 : param1);
         every = EVERY;
         tick = 0;
         samples = [];
      }

      /**
       * One sample.  `values` is the ball's x, y and then each moving part's
       * x, y, in the order the level made them.
       */
      public static function sample(param1:Array) : void
      {
         tick++;
         if(tick < every)
         {
            return;
         }
         tick = 0;
         var i:int = 0;
         while(i < width)
         {
            samples.push(i < param1.length ? Math.round(Number(param1[i])) : 0);
            i++;
         }
         if(samples.length % (width * 128) == 0 && encoded().length > LIMIT)
         {
            thin();
         }
      }

      /** Half the samples, twice the spacing: a shorter run, same shape. */
      private static function thin() : void
      {
         var kept:Array = [];
         var i:int = 0;
         while(i + width <= samples.length)
         {
            if(i / width % 2 == 0)
            {
               var k:int = 0;
               while(k < width)
               {
                  kept.push(samples[i + k]);
                  k++;
               }
            }
            i += width;
         }
         samples = kept;
         every *= 2;
      }

      public static function encoded() : String
      {
         var parts:Array = [];
         var i:int = 0;
         while(i + width <= samples.length)
         {
            var bits:Array = [];
            var k:int = 0;
            while(k < width)
            {
               bits.push(String(int(samples[i + k])));
               k++;
            }
            parts.push(bits.join(","));
            i += width;
         }
         return parts.join(";");
      }

      /**
       * "x,y;x,y;..." into a flat list, and how wide each sample is.  A run
       * recorded before parts were included has two numbers per sample; one
       * with four has a part in it.  null when it is not a replay at all.
       */
      public static function decode(param1:String) : Array
      {
         watchWidth = 2;
         if(param1 == null || param1.length == 0)
         {
            return null;
         }
         var out:Array = [];
         var first:Boolean = true;
         var parts:Array = param1.split(";");
         var i:int = 0;
         var widest:int = 2;
         while(i < parts.length)
         {
            var pair:String = parts[i];
            i++;
            if(pair.length == 0)
            {
               continue;
            }
            var values:Array = pair.split(",");
            if(values.length < 2)
            {
               continue;
            }
            var k:int = 0;
            var nums:Array = [];
            var good:Boolean = true;
            while(k < values.length)
            {
               var n:Number = Number(values[k]);
               if(isNaN(n))
               {
                  good = false;
                  break;
               }
               nums.push(n);
               k++;
            }
            if(!good || nums.length < 2)
            {
               continue;
            }
            if(first)
            {
               watchWidth = nums.length;
               first = false;
            }
            k = 0;
            while(k < watchWidth && k < nums.length)
            {
               out.push(nums[k]);
               k++;
            }
         }
         return out.length >= 2 ? out : null;
      }

      public static function startWatching(param1:Array, param2:String, param3:int) : void
      {
         watching = param1;
         at = 0;
         watchingName = param2;
         watchingTime = param3;
         if(watchWidth < 2)
         {
            watchWidth = 2;
         }
      }

      public static function stopWatching() : void
      {
         watching = [];
         at = 0;
         watchWidth = 2;
         watchingName = "";
         watchingTime = 0;
      }

      public static function isWatching() : Boolean
      {
         return watching != null && watching.length >= 2;
      }

      /** This frame's sample as `watchWidth` numbers, or null when spent. */
      public static function next() : Array
      {
         if(!isWatching())
         {
            return null;
         }
         var i:int = at * watchWidth;
         at++;
         if(i + 1 >= watching.length)
         {
            return null;
         }
         var out:Array = [];
         var k:int = 0;
         while(k < watchWidth && i + k < watching.length)
         {
            out.push(Number(watching[i + k]));
            k++;
         }
         return out;
      }

      /** Where the run ended: the world rests there once the path is spent. */
      public static function last() : Array
      {
         if(!isWatching())
         {
            return null;
         }
         var n:int = watching.length;
         var out:Array = [];
         var k:int = 0;
         while(k < watchWidth && n - watchWidth + k >= 0)
         {
            out.push(Number(watching[n - watchWidth + k]));
            k++;
         }
         return out.length >= 2 ? out : null;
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
