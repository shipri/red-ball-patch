package
{
   import flash.net.SharedObject;

   /**
    * The level the editor is building, where it is kept, and the text code it
    * comes out as.
    *
    * A block is `{k, x, y, rot}`: `k` indexes EditorBlocks.ALL (the block, its
    * shape and its physics), `x`/`y` are its place in the level and `rot` its
    * angle in degrees.  The layout survives a restart in a SharedObject next
    * to the game's own save file, and travels in a short text code -- the
    * same string a `.rb1l` file holds.
    *
    * The code is base36 with fixed widths.  Version 3 costs eleven characters a
    * block: `ii` the block, `xx` and `yy` its place in tens of pixels (biased
    * by 512, so negative places are fine), `r` its angle in whole turns of 15
    * degrees, `pp` what the block does -- see PartSettings -- and `tt` how far
    * it travels, in tens of pixels.  A forty-block level is under 500
    * characters.
    */
   public class EditorState
   {
      public static const LEVEL_ID:int = 100;

      /** Base36: digits, then letters; every character is a text-field safe one. */
      private static const DIGITS:String = "0123456789abcdefghijklmnopqrstuvwxyz";

      /** Sixteen degrees of freedom is plenty for a block's angle: 24 steps. */
      private static const ROT_STEP:Number = 15;

      /** Code version: 1 had no per-block settings, 2 had them, 3 has the track length. */
      public static const VERSION:String = "3";

      /** Places live in tens of pixels, biased by this so they can be negative. */
      private static const BIAS:int = 512;
      private static const MAXQ:int = 1295;

      public static var layout:Array = [];

      public static var startX:Number = 80;
      public static var startY:Number = 120;
      public static var goalX:Number = 420;
      public static var goalY:Number = 120;

      /** Whether the ball's start has been placed by hand, or is still the default. */
      public static var startSet:Boolean = false;

      private static var so:SharedObject;

      // ---- storage ----------------------------------------------------------

      public static function store() : SharedObject
      {
         if(so == null)
         {
            try
            {
               so = SharedObject.getLocal("RedBallEditor","/");
            }
            catch(e:Error)
            {
               so = null;
            }
         }
         return so;
      }

      private static function defaults() : void
      {
         layout = [];
         startX = 80;
         startY = 120;
         goalX = 420;
         goalY = 120;
         startSet = false;
      }

      public static function load() : void
      {
         defaults();
         var o:SharedObject = store();
         if(o == null || o.data == null)
         {
            return;
         }
         if(o.data.code is String && String(o.data.code).length > 6)
         {
            if(fromCode(String(o.data.code)) == null)
            {
               return;
            }
         }
         if(o.data.level is Array)
         {
            layout = o.data.level as Array;
            if(o.data.startX is Number)
            {
               startX = o.data.startX;
               startY = o.data.startY;
               goalX = o.data.goalX;
               goalY = o.data.goalY;
            }
            if(o.data.startSet is Boolean)
            {
               startSet = o.data.startSet;
            }
         }
      }

      public static function save() : void
      {
         var o:SharedObject = store();
         if(o == null)
         {
            return;
         }
         o.data.level = layout;
         o.data.startX = startX;
         o.data.startY = startY;
         o.data.goalX = goalX;
         o.data.goalY = goalY;
         o.data.startSet = startSet;
         o.data.code = toCode();
         try
         {
            o.flush();
         }
         catch(e:Error)
         {
         }
      }

      public static function clear() : void
      {
         defaults();
         save();
      }

      /**
       * Everything a build reads, so it can be lent to a watched run and given
       * back: a run carries the level it was made on, and watching it must not
       * take the level away from whoever is watching.
       */
      public static function snapshot() : Object
      {
         return {
            "layout":layout,
            "startX":startX,
            "startY":startY,
            "goalX":goalX,
            "goalY":goalY,
            "startSet":startSet
         };
      }

      public static function restore(param1:Object) : void
      {
         layout = param1.layout as Array;
         startX = Number(param1.startX);
         startY = Number(param1.startY);
         goalX = Number(param1.goalX);
         goalY = Number(param1.goalY);
         startSet = Boolean(param1.startSet);
      }

      public static function count() : int
      {
         return layout == null ? 0 : layout.length;
      }

      // ---- the text code ----------------------------------------------------

      private static function enc(param1:int, param2:int) : String
      {
         var s:String = "";
         var v:int = param1;
         var i:int = 0;
         while(i < param2)
         {
            s = DIGITS.charAt(v % 36) + s;
            v = int(v / 36);
            i++;
         }
         return s;
      }

      private static function dec(param1:String, param2:int, param3:int) : int
      {
         var v:int = 0;
         var i:int = 0;
         while(i < param3)
         {
            var c:int = DIGITS.indexOf(param1.charAt(param2 + i));
            if(c < 0)
            {
               return -1;
            }
            v = v * 36 + c;
            i++;
         }
         return v;
      }

      private static function quantise(param1:Number) : int
      {
         var q:int = Math.round(param1 / 10) + BIAS;
         if(q < 0)
         {
            q = 0;
         }
         if(q > MAXQ)
         {
            q = MAXQ;
         }
         return q;
      }

      private static function checksum(param1:String) : String
      {
         var sum:int = 0;
         var i:int = 0;
         while(i < param1.length)
         {
            sum = (sum * 31 + param1.charCodeAt(i) * (i + 7)) % 1296;
            i++;
         }
         if(sum < 0)
         {
            sum += 1296;
         }
         return enc(sum,2);
      }

      /** The whole level, as short a string as it goes. */
      public static function toCode() : String
      {
         var body:String = "";
         body += enc(startSet ? 1 : 0,1);
         body += enc(layout.length,2);
         body += enc(quantise(startX),2) + enc(quantise(startY),2);
         body += enc(quantise(goalX),2) + enc(quantise(goalY),2);
         var i:int = 0;
         while(i < layout.length)
         {
            var it:Object = layout[i];
            body += enc(int(it.k),2);
            body += enc(quantise(Number(it.x)),2) + enc(quantise(Number(it.y)),2);
            body += enc(int(Math.round(Number(it.rot) / ROT_STEP)) % 24,1);
            var part:Object = PartSettings.of(it,EditorBlocks.ALL[int(it.k)]);
            body += enc(PartSettings.toBits(part),2) + enc(PartSettings.toDist(part),2);
            i++;
         }
         return "RB1L" + VERSION + body + checksum(body);
      }

      /** null when the code loaded, otherwise why it did not. */
      public static function fromCode(param1:String) : String
      {
         if(param1 == null)
         {
            return "no code";
         }
         var s:String = param1;
         var out:String = "";
         var i:int = 0;
         while(i < s.length)
         {
            var ch:String = s.charAt(i);
            if(ch > " ")
            {
               out += ch;
            }
            i++;
         }
         s = out.toLowerCase();
         if(s.length > 5 && s.substr(0,4) == "rb1l")
         {
            s = s.substr(4);
         }
         var stride:int = 7;
         if(s.length > 0 && s.charAt(0) == "1")
         {
            s = s.substr(1);
         }
         else if(s.length > 0 && s.charAt(0) == "2")
         {
            s = s.substr(1);
            stride = 9;
         }
         else if(s.length > 0 && s.charAt(0) == "3")
         {
            s = s.substr(1);
            stride = 11;
         }
         else if(s.length > 0)
         {
            return "code is version " + s.charAt(0) + ", this build reads 1, 2 or 3";
         }
         if(s.length < 13)
         {
            return "code is too short";
         }
         var body:String = s.substr(0,s.length - 2);
         var check:String = s.substr(s.length - 2);
         if(checksum(body) != check)
         {
            return "code does not check out -- a character was lost";
         }
         var flag:int = dec(body,0,1);
         var n:int = dec(body,1,2);
         if(flag < 0 || n < 0 || body.length < 11 + n * stride)
         {
            return "code is truncated";
         }
         var xs:int = dec(body,3,2);
         var ys:int = dec(body,5,2);
         var gx:int = dec(body,7,2);
         var gy:int = dec(body,9,2);
         var items:Array = [];
         var at:int = 11;
         var j:int = 0;
         while(j < n)
         {
            var k:int = dec(body,at,2);
            var x:int = dec(body,at + 2,2);
            var y:int = dec(body,at + 4,2);
            var r:int = dec(body,at + 6,1);
            var bits:int = stride > 7 ? dec(body,at + 7,2) : -1;
            var dist:int = stride > 9 ? dec(body,at + 9,2) : 0;
            at += stride;
            if(k < 0 || x < 0 || y < 0 || r < 0)
            {
               return "code has a bad block at " + j;
            }
            if(k >= EditorBlocks.ALL.length)
            {
               return "code was made by a different build";
            }
            var item:Object = {"k":k,"x":(x - BIAS) * 10,"y":(y - BIAS) * 10,"rot":r * ROT_STEP};
            if(bits >= 0)
            {
               item.s = PartSettings.fromBits(bits);
               item.s.r = PartSettings.fromDist(dist);
            }
            items.push(item);
            j++;
         }
         defaults();
         layout = items;
         startX = (xs - BIAS) * 10;
         startY = (ys - BIAS) * 10;
         goalX = (gx - BIAS) * 10;
         goalY = (gy - BIAS) * 10;
         startSet = flag == 1;
         return null;
      }

      // ---- little helpers the editor wants ----------------------------------

      /** Where a new level should put the ball: left of what is built, above it. */
      public static function suggestStart() : void
      {
         if(layout.length == 0)
         {
            return;
         }
         var minX:Number = Number(layout[0].x);
         var minY:Number = Number(layout[0].y);
         var i:int = 1;
         while(i < layout.length)
         {
            minX = Math.min(minX,Number(layout[i].x));
            minY = Math.min(minY,Number(layout[i].y));
            i++;
         }
         startX = Math.round((minX - 40) / 10) * 10;
         startY = Math.round((minY - 60) / 10) * 10;
         goalX = Math.round((minX + 200) / 10) * 10;
         goalY = startY;
         startSet = true;
      }

      public static function cloneLayout() : Array
      {
         var out:Array = [];
         var i:int = 0;
         while(i < layout.length)
         {
            var it:Object = layout[i];
            var copy:Object = {"k":int(it.k),"x":Number(it.x),"y":Number(it.y),"rot":Number(it.rot)};
            if(it.s != null)
            {
               var part:Object = PartSettings.of(it,EditorBlocks.ALL[int(it.k)]);
               copy.s = PartSettings.fromBits(PartSettings.toBits(part));
               copy.s.r = int(part.r);
            }
            out.push(copy);
            i++;
         }
         return out;
      }
   }
}
