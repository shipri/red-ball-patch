package
{
   /**
    * A run, as everything that moved -- and the transport to watch it with.
    *
    * A replay is a recording of the world, not of the keys: the ball's place
    * and lean, the keys that were held, and where every part of the level was,
    * sampled by the clock so that a run plays back at the speed it was run at
    * whatever frame rate either machine manages.
    *
    * The level's own code travels in the recording.  That is what lets a run
    * be rebuilt exactly as it was run -- by someone who never made the level,
    * and after its author has edited it -- and the parts' places travel with
    * it too, so a block that was pushed, stacked or toppled is back where the
    * run left it rather than where a fresh build would put it.
    *
    * The text is numbers only, because that is what the board accepts:
    *
    *     v2 header   99999,2,<stepMs>,<parts>,<codeLen>,<3 chars of code>...
    *     a sample    <ballX>,<ballY>,<degrees>,<keys>,<part>,<x>,<y>,<deg>...
    *
    * The first record is the header; each record after it is one sample, and
    * only the parts that moved since the sample before are listed, so a level
    * with a hundred parts costs what its few moving ones cost.  A record that
    * does not start with 99999 is an older recording: a ball's `x,y` and a
    * pair per moving part, and nothing else.
    */
   public class Replay
   {
      /** One sample this often, in milliseconds of running time. */
      public static const STEP_MS:int = 100;

      /** Keep the text under what the board accepts (80 KB) with room to spare. */
      public static const LIMIT:int = 60000;

      /** What a v2 recording starts with; no ball is ever at that `x`. */
      public static const MAGIC:int = 99999;

      /** Numbers per sample while recording: ball x, y, degrees, keys, then 3 a part. */
      public static var width:int = 4;

      /** Parts in the level being recorded. */
      public static var parts:int = 0;

      /** How far apart samples are, both recorded and played. */
      public static var stepMs:int = STEP_MS;

      /** The run being recorded, flat: `width` numbers per sample. */
      public static var samples:Array = [];

      /** Running time of the run being recorded, in milliseconds. */
      public static var runMs:int = 0;

      /** The level it was run on, so it can be rebuilt from the run itself. */
      public static var code:String = "";

      /** Milliseconds since the last sample was taken. */
      private static var since:int = 0;

      /** The run being watched, flat, and where the transport is. */
      public static var watching:Array = [];
      public static var watchWidth:int = 2;
      public static var watchParts:int = 0;
      public static var watchCode:String = "";
      public static var watchStep:int = STEP_MS;
      public static var playMs:Number = 0;
      public static var playing:Boolean = false;

      /** Whose run it is, for the label. */
      public static var watchingName:String = "";
      public static var watchingTime:int = 0;

      public static function startRecording(param1:int, param2:String = "") : void
      {
         parts = param1 < 0 ? 0 : param1;
         width = 4 + 3 * parts;
         code = param2 == null ? "" : String(param2);
         stepMs = STEP_MS;
         runMs = 0;
         since = 0;
         samples = [];
      }

      /**
       * One frame of a run: `values` is the ball's x, y, angle in degrees and
       * the keys held, then each part's x, y and angle.  `delta` is how long
       * that frame took, in milliseconds.
       */
      public static function tick(param1:Array, param2:int) : Boolean
      {
         if(param2 < 0)
         {
            param2 = 0;
         }
         runMs += param2;
         since += param2;
         if(since < stepMs)
         {
            return false;
         }
         since -= stepMs;
         var i:int = 0;
         while(i < width)
         {
            samples.push(i < param1.length ? Math.round(Number(param1[i])) : 0);
            i++;
         }
         if(samples.length % (width * 64) == 0 && encoded().length > LIMIT)
         {
            thin();
         }
         return true;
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

      /** One character of a level code as a number, and back. */
      private static function b36(param1:String) : int
      {
         var i:int = "0123456789abcdefghijklmnopqrstuvwxyz".indexOf(param1.toLowerCase());
         return i < 0 ? 0 : i;
      }

      private static function b36char(param1:int) : String
      {
         return "0123456789abcdefghijklmnopqrstuvwxyz".charAt(param1 < 0 ? 0 : param1 % 36);
      }

      public static function encoded() : String
      {
         var out:Array = [];
         var head:Array = [MAGIC,2,stepMs,parts,code.length];
         var i:int = 0;
         while(i < code.length)
         {
            var v:int = 0;
            var k:int = 0;
            while(k < 3)
            {
               v = v * 36 + b36(i + k < code.length ? code.charAt(i + k) : "0");
               k++;
            }
            head.push(v);
            i += 3;
         }
         out.push(head.join(","));

         var n:int = int(samples.length / width);
         var s:int = 0;
         while(s < n)
         {
            var base:int = s * width;
            var rec:Array = [int(samples[base]),int(samples[base + 1]),int(samples[base + 2]),int(samples[base + 3])];
            var p:int = 0;
            while(p < parts)
            {
               var at:int = base + 4 + p * 3;
               var x:int = int(samples[at]);
               var y:int = int(samples[at + 1]);
               var r:int = int(samples[at + 2]);
               var changed:Boolean = s == 0;
               if(!changed)
               {
                  var was:int = base - width + 4 + p * 3;
                  changed = x != int(samples[was]) || y != int(samples[was + 1]) || r != int(samples[was + 2]);
               }
               if(changed)
               {
                  rec.push(p);
                  rec.push(x);
                  rec.push(y);
                  rec.push(r);
               }
               p++;
            }
            out.push(rec.join(","));
            s++;
         }
         return out.join(";");
      }

      /** A record of the text as numbers; empty when it is not all numbers. */
      private static function numbers(param1:String) : Array
      {
         var out:Array = [];
         if(param1 == null || param1.length == 0)
         {
            return out;
         }
         var parts:Array = param1.split(",");
         var i:int = 0;
         while(i < parts.length)
         {
            var n:Number = Number(parts[i]);
            if(isNaN(n))
            {
               return [];
            }
            out.push(n);
            i++;
         }
         return out;
      }

      /**
       * Replay text into a flat list of samples, and what each sample holds.
       * Returns null when it is not a replay at all.
       */
      public static function decode(param1:String) : Array
      {
         watchWidth = 2;
         watchParts = 0;
         watchCode = "";
         watchStep = STEP_MS;
         if(param1 == null || param1.length == 0)
         {
            return null;
         }
         var records:Array = param1.split(";");
         var first:Array = numbers(records[0]);
         if(first.length >= 5 && int(first[0]) == MAGIC)
         {
            return decodeTwo(first,records);
         }
         return decodeOne(records);
      }

      /** An older recording: the ball's `x,y` and a pair per moving part. */
      private static function decodeOne(param1:Array) : Array
      {
         var out:Array = [];
         var i:int = 0;
         while(i < param1.length)
         {
            var nums:Array = numbers(param1[i]);
            i++;
            if(nums.length < 2)
            {
               continue;
            }
            if(watchWidth < 2)
            {
               watchWidth = 2;
            }
            if(out.length == 0)
            {
               watchWidth = nums.length;
            }
            var k:int = 0;
            while(k < watchWidth && k < nums.length)
            {
               out.push(nums[k]);
               k++;
            }
         }
         return out.length >= 2 ? out : null;
      }

      /** A recording with a header: the level, the parts, and every part's place. */
      private static function decodeTwo(param1:Array, param2:Array) : Array
      {
         var step:int = int(param1[2]);
         if(step < 10 || step > 1000)
         {
            step = STEP_MS;
         }
         watchStep = step;
         var n:int = int(param1[3]);
         if(n < 0)
         {
            n = 0;
         }
         var len:int = int(param1[4]);
         var name:String = "";
         var at:int = 5;
         while(at < param1.length && name.length < len)
         {
            var v:int = int(param1[at]);
            var chunk:String = "";
            var k:int = 0;
            while(k < 3)
            {
               chunk = b36char(v) + chunk;
               v = int(v / 36);
               k++;
            }
            name += chunk;
            at++;
         }
         watchParts = n;
         watchCode = name.length > len ? name.substr(0,len) : name;
         watchWidth = 4 + 3 * n;

         var state:Array = [];
         var i:int = 0;
         while(i < watchWidth)
         {
            state.push(0);
            i++;
         }
         var out:Array = [];
         var r:int = 1;
         while(r < param2.length)
         {
            var nums:Array = numbers(param2[r]);
            r++;
            if(nums.length < 4)
            {
               continue;
            }
            state[0] = int(nums[0]);
            state[1] = int(nums[1]);
            state[2] = int(nums[2]);
            state[3] = int(nums[3]);
            var j:int = 4;
            while(j + 3 < nums.length)
            {
               var pi:int = int(nums[j]);
               if(pi >= 0 && pi < n)
               {
                  state[4 + pi * 3] = int(nums[j + 1]);
                  state[5 + pi * 3] = int(nums[j + 2]);
                  state[6 + pi * 3] = int(nums[j + 3]);
               }
               j += 4;
            }
            var c:int = 0;
            while(c < watchWidth)
            {
               out.push(state[c]);
               c++;
            }
         }
         return out.length >= watchWidth ? out : null;
      }

      /** Watch a run: `spacing` is how far apart its samples are, in ms. */
      public static function startWatching(param1:Array, param2:String, param3:int, param4:int = STEP_MS) : void
      {
         watching = param1;
         playMs = 0;
         playing = true;
         stepMs = param4 >= 10 && param4 <= 1000 ? param4 : (watchStep >= 10 && watchStep <= 1000 ? watchStep : STEP_MS);
         watchingName = param2 == null ? "" : String(param2);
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
         watchParts = 0;
         watchCode = "";
         stepMs = STEP_MS;
         watchingName = "";
         watchingTime = 0;
      }

      public static function isWatching() : Boolean
      {
         return watching != null && watching.length >= 2;
      }

      /** The level the watched run was made on, so it can be rebuilt from it. */
      public static function levelCode() : String
      {
         return watchCode == null ? "" : watchCode;
      }

      /** Hand a run the level it was made on when its own does not carry one. */
      public static function setLevelCode(param1:String) : void
      {
         watchCode = param1 == null ? "" : String(param1);
      }

      /** Parts the watched run carries. */
      public static function partCount() : int
      {
         return watchParts;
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
         var i:int = int(playMs / stepMs);
         if(i < 0)
         {
            i = 0;
         }
         var n:int = total();
         if(n > 0 && i > n - 1)
         {
            i = n - 1;
         }
         return i;
      }

      /** The last place the transport can be, in milliseconds. */
      public static function end() : Number
      {
         var n:int = total();
         return n < 1 ? 0 : (n - 1) * stepMs;
      }

      /** How far through the run the transport is: 0 to 1. */
      public static function progress() : Number
      {
         var e:Number = end();
         return e <= 0 ? 0 : playMs / e;
      }

      /** Let the transport run (or stop it) for `delta` milliseconds. */
      public static function advance(param1:int) : void
      {
         if(!isWatching() || !playing)
         {
            return;
         }
         playMs += param1 < 0 ? 0 : param1;
         if(playMs >= end())
         {
            playMs = end();
            playing = false;
         }
      }

      public static function pause() : void
      {
         playing = false;
      }

      public static function unpause() : void
      {
         if(isWatching() && playMs < end())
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

      /** Put the transport at `param1` milliseconds into the run. */
      public static function seek(param1:Number) : void
      {
         if(!isWatching())
         {
            return;
         }
         if(param1 < 0)
         {
            param1 = 0;
         }
         if(param1 > end())
         {
            param1 = end();
         }
         playMs = param1;
      }

      /** Put the transport `param1` (0 to 1) through the run. */
      public static function seekFrac(param1:Number) : void
      {
         if(param1 < 0)
         {
            param1 = 0;
         }
         if(param1 > 1)
         {
            param1 = 1;
         }
         seek(param1 * end());
      }

      /** The keys held at the transport's place: 1 left, 2 right, 4 up, 8 jumped. */
      public static function mask() : int
      {
         if(!isWatching() || watchWidth < 4)
         {
            return 0;
         }
         var at:int = index() * watchWidth + 3;
         return at < watching.length ? int(watching[at]) : 0;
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
