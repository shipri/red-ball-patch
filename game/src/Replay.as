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
    * The level's own code travels in the recording, so a run is rebuilt from
    * the level it was run on -- by someone who never made it, or after its
    * author edited it -- and every part travels with it, so a block that was
    * pushed, stacked or toppled is back where the run left it.
    *
    * Records are numbers only, because that is what the board accepts:
    *
    *     header  99999,3,<stepMs>,<parts>,<layout id>...,<codeLen>,<3 chars>...
    *     first   <ballX>,<ballY>,<ballDeg>,<keys>,<part>,<x>,<y>,<deg>...
    *     then    <ballX>,<ballY>,<turn>,<keys>,<part>,<dx>,<dy>,<turn>...
    *
    * Places are tenths of a pixel and angles tenths of a degree; every sample
    * after the first says how far things moved since the sample before, and
    * a turn is the short way round, so a spinning part or a rolling ball is
    * never sent the long way and nothing drifts.  Parts are named by the
    * layout slot they came from, not by the order they were built in, so a
    * rebuild that cannot make one of them cannot put the others out of step.
    */
   public class Replay
   {
      /** One sample this often, in milliseconds of running time. */
      public static const STEP_MS:int = 100;

      /** Keep the text under what the board accepts (80 KB) with room to spare. */
      public static const LIMIT:int = 60000;

      /** What a recording starts with; no ball is ever at that `x`. */
      public static const MAGIC:int = 99999;

      /** Numbers per sample while recording: ball x, y, degrees, keys, then 3 a part. */
      public static var width:int = 4;

      /** Parts in the level being recorded, and their layout slots. */
      public static var parts:int = 0;
      public static var slots:Array = [];

      /**
       * One frame of the game, in milliseconds.  The level steps its world a
       * fixed 1/30 of a second per frame whatever the machine is doing, so a
       * run is recorded and played back against *that* clock rather than the
       * wall clock: a run then moves at exactly the speed the player's ball
       * moves at, on a fast machine and a slow one alike, because both are
       * stepping one physics frame per frame.
       */
      public static const FRAME_MS:Number = 1000 / 30;

      /** How far apart samples are, both recorded and played. */
      public static var stepMs:int = STEP_MS;

      /** The run being recorded, flat: `width` numbers per sample. */
      public static var samples:Array = [];

      /** Running time of the run being recorded, in milliseconds. */
      /**
       * How much *simulation* the run has moved through, in milliseconds.
       *
       * Not the wall clock: the physics steps once a frame, so a machine that
       * is dropping frames is running the level slower in real time, and a
       * run's time should measure the level, not the machine.  The
       * microseconds are kept so a thousand steps of 33.3ms do not drift a
       * whole millisecond.
       */
      public static var runMs:int = 0;

      private static var runUs:int = 0;

      /** The level it was run on, so it can be rebuilt from the run itself. */
      public static var code:String = "";

      /** Milliseconds of the level's own clock since the last sample. */
      private static var since:Number = 0;

      /** The run being watched, flat, and where the transport is. */
      public static var watching:Array = [];
      public static var watchWidth:int = 2;
      public static var watchParts:int = 0;
      public static var watchSlots:Array = [];
      /** Tenths per unit in the run being watched: 10 for this build, 1 older. */
      public static var watchScale:int = 10;
      public static var watchCode:String = "";
      public static var watchStep:int = STEP_MS;
      public static var playMs:Number = 0;
      public static var playing:Boolean = false;

      /** The run's own wall-clock length, so the bar can read in real seconds. */
      public static var watchWall:int = 0;

      /** Whose run it is, for the label. */
      public static var watchingName:String = "";
      public static var watchingTime:int = 0;

      /** Runs being watched beside it -- or raced against -- as balls. */
      public static var ghosts:Array = [];
      public static var racing:Boolean = false;
      public static var raceMs:Number = 0;

      /** The colours ghosts are drawn in, in the order they are added. */
      private static const COLOURS:Array = [0xFF7B72,0x7FD4FF,0xFFC24A,0x9BE86A,0xC79BFF,0x8CE1D7];

      /** Throw the buffers away: a page playtest keeps nothing. */
      public static function clearAll() : void
      {
         samples = [];
         ghosts = [];
         watching = [];
         runMs = 0;
         runUs = 0;
         playing = false;
         racing = false;
      }

      public static function startRecording(param1:Array, param2:String = "") : void
      {
         slots = param1 == null ? [] : param1;
         parts = slots.length;
         width = 4 + 3 * parts;
         code = param2 == null ? "" : String(param2);
         stepMs = STEP_MS;
         runMs = 0;
         runUs = 0;
         // the first frame of the run is its first sample, so sample n sits at
         // n steps into the run and a raced run starts where the player does
         since = stepMs;
         samples = [];
      }

      /**
       * One frame of a run: `values` is the ball's x, y, angle and the keys
       * held, then each part's x, y and angle -- places in tenths of a pixel,
       * angles in tenths of a degree.  `delta` is how long that frame took.
       */
      public static function tick(param1:Array, param2:Number) : Boolean
      {
         if(!(param2 > 0))
         {
            param2 = 0;
         }
         runUs += Math.round(Number(param2) * 1000);
         runMs = Math.round(runUs / 1000);
         since += FRAME_MS;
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

      /** A turn the short way round, in tenths of a degree. */
      private static function turn(param1:int) : int
      {
         var d:int = param1 % 3600;
         if(d > 1800)
         {
            d -= 3600;
         }
         if(d < -1800)
         {
            d += 3600;
         }
         return d;
      }

      public static function encoded() : String
      {
         var out:Array = [];
         var head:Array = [MAGIC,3,stepMs,parts];
         var i:int = 0;
         while(i < parts)
         {
            head.push(int(slots[i]));
            i++;
         }
         head.push(code.length);
         i = 0;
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

         var wasX:Array = [];
         var wasY:Array = [];
         var wasA:Array = [];
         var p:int = 0;
         while(p < parts)
         {
            wasX.push(0);
            wasY.push(0);
            wasA.push(0);
            p++;
         }

         var n:int = int(samples.length / width);
         var s:int = 0;
         var ballTurn:int = 0;
         while(s < n)
         {
            var base:int = s * width;
            var bx:int = int(samples[base]);
            var by:int = int(samples[base + 1]);
            var ba:int = int(samples[base + 2]);
            var keys:int = int(samples[base + 3]);
            var rec:Array = [bx,by,s == 0 ? ba : turn(ba - ballTurn),keys];
            if(s == 0)
            {
               ballTurn = ba;
            }
            else
            {
               ballTurn += turn(ba - ballTurn);
            }

            p = 0;
            while(p < parts)
            {
               var at:int = base + 4 + p * 3;
               var x:int = int(samples[at]);
               var y:int = int(samples[at + 1]);
               var a:int = int(samples[at + 2]);
               if(s == 0)
               {
                  rec.push(p);
                  rec.push(x);
                  rec.push(y);
                  rec.push(a);
                  wasX[p] = x;
                  wasY[p] = y;
                  wasA[p] = a;
               }
               else
               {
                  var dx:int = x - int(wasX[p]);
                  var dy:int = y - int(wasY[p]);
                  var da:int = turn(a - int(wasA[p]));
                  if(dx != 0 || dy != 0 || da != 0)
                  {
                     rec.push(p);
                     rec.push(dx);
                     rec.push(dy);
                     rec.push(da);
                     wasX[p] = x;
                     wasY[p] = y;
                     wasA[p] = a;
                  }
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
         var pieces:Array = param1.split(",");
         var i:int = 0;
         while(i < pieces.length)
         {
            var n:Number = Number(pieces[i]);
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
       * Replay text into a run: { samples, width, parts, slots, code, step }.
       * null when it is not a replay at all.
       */
      public static function decode(param1:String) : Object
      {
         if(param1 == null || param1.length == 0)
         {
            return null;
         }
         var records:Array = param1.split(";");
         var first:Array = numbers(records[0]);
         if(first.length >= 5 && int(first[0]) == MAGIC)
         {
            return int(first[1]) >= 3 ? decodeThree(first,records) : decodeTwo(first,records);
         }
         return decodeOne(records);
      }

      /** An older recording: the ball's `x,y` and a pair per moving part. */
      private static function decodeOne(param1:Array) : Object
      {
         var out:Array = [];
         var width:int = 2;
         var i:int = 0;
         while(i < param1.length)
         {
            var nums:Array = numbers(param1[i]);
            i++;
            if(nums.length < 2)
            {
               continue;
            }
            if(out.length == 0)
            {
               width = nums.length;
            }
            var k:int = 0;
            while(k < width && k < nums.length)
            {
               out.push(nums[k]);
               k++;
            }
         }
         return out.length >= 2 ? {"samples":out,"width":width,"parts":0,"slots":[],"code":"","step":STEP_MS,"scale":1} : null;
      }

      /** A recording with a header but no layout slots: the first two versions. */
      private static function decodeTwo(param1:Array, param2:Array) : Object
      {
         var n:int = int(param1[3]);
         if(n < 0)
         {
            n = 0;
         }
         var slots:Array = [];
         var i:int = 0;
         while(i < n)
         {
            slots.push(i);
            i++;
         }
         var run:Object = decodeBody(param1,param2,4,n,slots);
         if(run != null)
         {
            run.scale = 1;
         }
         return run;
      }

      /** The header this build writes: layout slots, then the level's code. */
      private static function decodeThree(param1:Array, param2:Array) : Object
      {
         var n:int = int(param1[3]);
         if(n < 0)
         {
            n = 0;
         }
         var slots:Array = [];
         var at:int = 4;
         var i:int = 0;
         while(i < n && at < param1.length)
         {
            slots.push(int(param1[at]));
            at++;
            i++;
         }
         var run:Object = decodeBody(param1,param2,at,n,slots);
         if(run != null)
         {
            run.scale = 10;
         }
         return run;
      }

      /** The samples themselves, wherever the header put the code. */
      private static function decodeBody(param1:Array, param2:Array, param3:int, param4:int, param5:Array) : Object
      {
         var step:int = int(param1[2]);
         if(step < 10 || step > 1000)
         {
            step = STEP_MS;
         }
         var len:int = param3 < param1.length ? int(param1[param3]) : 0;
         param3++;
         var name:String = "";
         var at:int = param3;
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
         var code:String = name.length > len ? name.substr(0,len) : name;

         var width:int = 4 + 3 * param4;
         var pos:Array = [];
         var ang:Array = [];
         var i:int = 0;
         while(i < param4)
         {
            pos.push(0);
            pos.push(0);
            ang.push(0);
            i++;
         }
         var ballX:int = 0;
         var ballY:int = 0;
         var ballA:int = 0;
         var out:Array = [];
         var r:int = 1;
         var firstRecord:Boolean = true;
         while(r < param2.length)
         {
            var nums:Array = numbers(param2[r]);
            r++;
            if(nums.length < 4)
            {
               continue;
            }
            ballX = int(nums[0]);
            ballY = int(nums[1]);
            if(firstRecord)
            {
               ballA = int(nums[2]);
            }
            else
            {
               ballA += int(nums[2]);
            }
            out.push(ballX);
            out.push(ballY);
            out.push(ballA);
            out.push(int(nums[3]));

            var j:int = 4;
            while(j + 3 < nums.length)
            {
               var pi:int = int(nums[j]);
               if(pi >= 0 && pi < param4)
               {
                  if(firstRecord)
                  {
                     // the first record's parts are absolute places
                     pos[pi * 2] = int(nums[j + 1]);
                     pos[pi * 2 + 1] = int(nums[j + 2]);
                     ang[pi] = int(nums[j + 3]);
                  }
                  else
                  {
                     pos[pi * 2] = int(pos[pi * 2]) + int(nums[j + 1]);
                     pos[pi * 2 + 1] = int(pos[pi * 2 + 1]) + int(nums[j + 2]);
                     ang[pi] = int(ang[pi]) + int(nums[j + 3]);
                  }
               }
               j += 4;
            }
            var q:int = 0;
            while(q < param4)
            {
               out.push(int(pos[q * 2]));
               out.push(int(pos[q * 2 + 1]));
               out.push(int(ang[q]));
               q++;
            }
            firstRecord = false;
         }
         if(out.length < width)
         {
            return null;
         }
         return {"samples":out,"width":width,"parts":param4,"slots":param5,"code":code,"step":step,"scale":1};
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
         watchWall = param3 > 0 ? param3 : 0;
         if(watchWidth < 2)
         {
            watchWidth = 2;
         }
      }

      /** Put a decoded run in place as the one being watched. */
      public static function watchEntry(param1:Object) : void
      {
         if(param1 == null)
         {
            return;
         }
         watchWidth = int(param1.width);
         watchParts = int(param1.parts);
         watchSlots = param1.slots as Array;
         watchCode = String(param1.code);
         watchStep = int(param1.step);
         watchScale = int(param1.scale) < 1 ? 1 : int(param1.scale);
         startWatching(param1.samples as Array,String(param1.name),int(param1.time),int(param1.step));
      }

      public static function stopWatching() : void
      {
         watching = [];
         playMs = 0;
         playing = false;
         watchWidth = 2;
         watchParts = 0;
         watchSlots = [];
         watchScale = 10;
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

      /** Parts the watched run carries, and where they sat in the layout. */
      public static function partCount() : int
      {
         return watchParts;
      }

      public static function partSlots() : Array
      {
         return watchSlots == null ? [] : watchSlots;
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

      /**
       * The transport's place as the run's own wall clock reads it: the
       * timeline is kept in the level's frames, and a run that was filed at
       * 0:12.300 reads 0:12.300 here too, whatever the machine's frame rate.
       */
      public static function shown(param1:Number) : Number
      {
         var e:Number = end();
         if(watchWall <= 0 || e <= 0)
         {
            return param1;
         }
         return param1 * watchWall / e;
      }

      /** How far through the run the transport is: 0 to 1. */
      public static function progress() : Number
      {
         var e:Number = end();
         return e <= 0 ? 0 : playMs / e;
      }

      /** Let the transport run one frame of the level's clock. */
      public static function advance(param1:int) : void
      {
         if(!isWatching() || !playing)
         {
            return;
         }
         playMs += FRAME_MS;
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
       * samples either side of it, in pixels and degrees.  null when there is
       * nothing to show.
       */
      public static function place() : Array
      {
         if(!isWatching())
         {
            return null;
         }
         var raw:Array = spot(watching,watchWidth,stepMs,playMs);
         if(raw == null)
         {
            return null;
         }
         var out:Array = [];
         var scale:Number = watchScale < 1 ? 1 : watchScale;
         var i:int = 0;
         while(i < raw.length)
         {
            out.push(Number(raw[i]) / scale);
            i++;
         }
         return out;
      }

      /** A run's world at `param4` milliseconds, in tenths. */
      private static function spot(param1:Array, param2:int, param3:int, param4:Number) : Array
      {
         if(param1 == null || param1.length < param2 || param2 < 2)
         {
            return null;
         }
         var total:int = int(param1.length / param2);
         var exact:Number = param4 / param3;
         var i:int = int(Math.floor(exact));
         if(i < 0)
         {
            i = 0;
         }
         if(i > total - 1)
         {
            i = total - 1;
         }
         var frac:Number = exact - i;
         if(i >= total - 1)
         {
            frac = 0;
         }
         var a:int = i * param2;
         var b:int = frac > 0 ? a + param2 : a;
         var out:Array = [];
         var k:int = 0;
         while(k < param2 && a + k < param1.length)
         {
            var first:Number = Number(param1[a + k]);
            var second:Number = b + k < param1.length ? Number(param1[b + k]) : first;
            out.push(first + (second - first) * frac);
            k++;
         }
         return out.length >= 2 ? out : null;
      }

      // ---- runs beside the one being watched, or raced against ---------------

      /** A decoded run, ready to be shown: the entry a board hands over. */
      public static function entry(param1:String, param2:String, param3:int, param4:int) : Object
      {
         var run:Object = decode(param1);
         if(run == null)
         {
            return null;
         }
         run.name = param2 == null ? "?" : String(param2);
         run.time = param3;
         if(param4 >= 10 && param4 <= 1000)
         {
            run.step = param4;
         }
         return run;
      }

      /** Runs to show beside the player: balls that move with the transport. */
      public static function startGhosts(param1:Array) : void
      {
         ghosts = [];
         var i:int = 0;
         while(i < param1.length)
         {
            var e:Object = param1[i];
            if(e != null)
            {
               e.colour = COLOURS[ghosts.length % COLOURS.length];
               ghosts.push(e);
            }
            i++;
         }
         raceMs = 0;
      }

      public static function stopGhosts() : void
      {
         ghosts = [];
         racing = false;
         raceMs = 0;
      }

      public static function ghostCount() : int
      {
         return ghosts.length;
      }

      public static function isGhosting() : Boolean
      {
         return ghosts.length > 0;
      }

      /** Put a raced run back at its start, for a run that starts over. */
      public static function resetRace() : void
      {
         raceMs = 0;
      }

      /** Let a raced run go on, while the player's own clock runs. */
      public static function advanceRace(param1:int) : void
      {
         if(!racing || param1 <= 0)
         {
            return;
         }
         var e:Object = ghosts.length > 0 ? ghosts[0] : null;
         if(e == null)
         {
            return;
         }
         var last:int = (int(e.samples.length / int(e.width)) - 1) * int(e.step);
         raceMs += FRAME_MS;
         if(raceMs > last)
         {
            raceMs = last < 0 ? 0 : last;
         }
      }

      /** Where a ghost is: { x, y, deg } in pixels and degrees, or null. */
      public static function ghostAt(param1:int) : Array
      {
         if(param1 < 0 || param1 >= ghosts.length)
         {
            return null;
         }
         var e:Object = ghosts[param1];
         var ms:int = racing ? raceMs : int(playMs);
         var raw:Array = spot(e.samples as Array,int(e.width),int(e.step),ms);
         if(raw == null)
         {
            return null;
         }
         var scale:Number = int(e.scale) < 1 ? 1 : Number(e.scale);
         return [Number(raw[0]) / scale,Number(raw[1]) / scale,Number(raw[2]) / scale];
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
