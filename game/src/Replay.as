package
{
   /**
    * A run, as the things that moved -- and the transport to watch it with.
    *
    * Recording positions rather than keypresses means a replay plays back even
    * when the physics would step differently on another machine: what is
    * watched is what happened.  A sample is the ball's place and then the
    * place of every part that travels a track, all in world pixels, and the
    * samples are taken by the clock rather than by the frame: one every
    * `stepMs` milliseconds of running time.  That is what makes a run play
    * back at the speed it was run at, whatever frame rate the player's machine
    * manages -- and the spacing travels with the replay, so a run recorded at
    * one rate plays correctly at another.
    *
    * Watching is a transport: play or pause, step a sample at a time, and the
    * places in between are interpolated so the ball glides rather than jumps.
    */
   public class Replay
   {
      /** One sample this often, in milliseconds of running time. */
      public static const STEP_MS:int = 100;

      /** Keep the text under what the board accepts (80 KB) with room to spare. */
      public static const LIMIT:int = 60000;

      /** Numbers in one sample: the ball, then two per moving part. */
      public static var width:int = 2;

      /** How far apart samples are, both recorded and played. */
      public static var stepMs:int = STEP_MS;

      /** The run being recorded, flat: `width` numbers per sample. */
      public static var samples:Array = [];

      /** Running time of the run being recorded, in milliseconds. */
      public static var runMs:int = 0;

      /** Milliseconds since the last sample was taken. */
      private static var since:int = 0;

      /** The run being watched, flat, and where the transport is. */
      public static var watching:Array = [];
      public static var watchWidth:int = 2;
      public static var playMs:Number = 0;
      public static var playing:Boolean = false;

      /** Whose run it is, for the label. */
      public static var watchingName:String = "";
      public static var watchingTime:int = 0;

      public static function startRecording(param1:int) : void
      {
         width = 2 + 2 * (param1 < 0 ? 0 : param1);
         stepMs = STEP_MS;
         runMs = 0;
         since = 0;
         samples = [];
      }

      /**
       * One frame of a run: `values` is the ball's x, y and then each moving
       * part's x, y.  `delta` is how long that frame took, in milliseconds.
       */
      public static function tick(param1:Array, param2:int) : void
      {
         if(param2 < 0)
         {
            param2 = 0;
         }
         runMs += param2;
         since += param2;
         if(since < stepMs)
         {
            return;
         }
         since -= stepMs;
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
         stepMs *= 2;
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

      /** Watch a run: `spacing` is how far apart its samples are, in ms. */
      public static function startWatching(param1:Array, param2:String, param3:int, param4:int = STEP_MS) : void
      {
         watching = param1;
         playMs = 0;
         playing = true;
         stepMs = param4 >= 10 && param4 <= 1000 ? param4 : STEP_MS;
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
         playMs = 0;
         playing = false;
         watchWidth = 2;
         stepMs = STEP_MS;
         watchingName = "";
         watchingTime = 0;
      }

      public static function isWatching() : Boolean
      {
         return watching != null && watching.length >= 2;
      }

      /** Samples in the run being watched. */
      public static function total() : int
      {
         if(!isWatching() || watchWidth < 1)
         {
            return 0;
         }
         return int(watching.length / watchWidth);
      }

      /** Which sample the transport is on, or just past. */
      public static function index() : int
      {
         return int(playMs / stepMs);
      }

      /** Let the transport run (or stop it) for `delta` milliseconds. */
      public static function advance(param1:int) : void
      {
         if(!isWatching() || !playing)
         {
            return;
         }
         var end:Number = (total() - 1) * stepMs;
         playMs += param1 < 0 ? 0 : param1;
         if(playMs >= end)
         {
            playMs = end;
            playing = false;
         }
      }

      public static function pause() : void
      {
         playing = false;
      }

      public static function unpause() : void
      {
         if(isWatching() && playMs < (total() - 1) * stepMs)
         {
            playing = true;
         }
      }

      /** Move `param1` samples, staying inside the run. */
      public static function stepBy(param1:int) : void
      {
         if(!isWatching())
         {
            return;
         }
         playing = false;
         var to:int = index() + param1;
         if(to < 0)
         {
            to = 0;
         }
         if(to > total() - 1)
         {
            to = total() - 1;
         }
         playMs = to * stepMs;
      }

      /**
       * Where everything was at the transport's place, gliding between the
       * samples either side of it.  null when there is nothing to show.
       */
      public static function place() : Array
      {
         if(!isWatching())
         {
            return null;
         }
         var totalSamples:int = total();
         if(totalSamples < 1)
         {
            return null;
         }
         var exact:Number = playMs / stepMs;
         var i:int = int(Math.floor(exact));
         if(i < 0)
         {
            i = 0;
         }
         if(i > totalSamples - 1)
         {
            i = totalSamples - 1;
         }
         var frac:Number = exact - i;
         if(i >= totalSamples - 1)
         {
            frac = 0;
         }
         var a:int = i * watchWidth;
         var b:int = frac > 0 ? a + watchWidth : a;
         var out:Array = [];
         var k:int = 0;
         while(k < watchWidth && a + k < watching.length)
         {
            var first:Number = Number(watching[a + k]);
            var second:Number = b + k < watching.length ? Number(watching[b + k]) : first;
            out.push(first + (second - first) * frac);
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
