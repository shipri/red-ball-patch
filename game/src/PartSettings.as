package
{
   /**
    * What a placed block does.
    *
    * In the game a block's behaviour is in the level's code, not in the art:
    * level 7's platforms move because `Level_7.as` moves them.  A block put
    * down in the editor has no level of its own, so the editor gives it these
    * settings instead, and `CustomLevel` carries them out: whether it kills,
    * whether it is nailed down, and whether and how fast it slides.
    *
    * The defaults come from what the block is called and what its own level
    * made of it, so a `killStar` kills and a `movePlatform` moves without
    * anyone having to say so; the editor's chips then change them one block
    * at a time.
    */
   public class PartSettings
   {
      public static const MOVE_NONE:int = 0;
      public static const MOVE_X:int = 1;
      public static const MOVE_Y:int = 2;

      /** Pixels a second for the three speeds. */
      public static const SPEEDS:Array = [45,90,180];

      /** How far a part travels, as a multiple of its own size. */
      public static const REACH:Array = [1,1.5,2.5];

      /** What the block's name says it does. */
      public static function defaults(param1:String, param2:Number) : Object
      {
         var n:String = param1.toLowerCase();
         // "startPlatform" has a star in it, but it is a platform, not a spike.
         var kill:int = 0;
         if(n.indexOf("start") != 0 && (n.indexOf("kill") >= 0 || n.indexOf("axe") >= 0 || n.indexOf("boom") >= 0 || n.indexOf("danger") >= 0 || n.indexOf("voronka") >= 0 || n.indexOf("star") >= 0))
         {
            kill = 1;
         }
         var move:int = MOVE_NONE;
         // Only what a level is built around travelling starts out travelling; a
         // ceiling is a ceiling until the editor says otherwise.
         if(n.indexOf("move") >= 0 || n.indexOf("drop") >= 0 || n.indexOf("jump") >= 0 || n.indexOf("catapult") >= 0 || n.indexOf("koleso") >= 0 || n.indexOf("vagon") >= 0 || n.indexOf("crank") >= 0 || n.indexOf("lift") >= 0)
         {
            move = MOVE_X;
         }
         var anchored:int = param2 > 0 ? 0 : 1;
         return {"k":kill,"a":anchored,"m":move,"v":1,"r":0};
      }

      /** The settings a layout entry has: its own, over its block's defaults. */
      public static function of(param1:Object, param2:Object) : Object
      {
         var d:Object = defaults(String(param2.n),Number(param2.d));
         if(param1 == null || param1.s == null)
         {
            return d;
         }
         var s:Object = param1.s;
         if(s.k is Number)
         {
            d.k = int(s.k);
         }
         if(s.a is Number)
         {
            d.a = int(s.a);
         }
         if(s.m is Number)
         {
            d.m = int(s.m);
         }
         if(s.v is Number)
         {
            d.v = int(s.v);
         }
         if(s.r is Number)
         {
            d.r = int(s.r);
         }
         return d;
      }

      /** Six bits: kill, unanchored, two for the axis, two for the speed. */
      public static function toBits(param1:Object) : int
      {
         var b:int = 0;
         if(int(param1.k) != 0)
         {
            b |= 1;
         }
         if(int(param1.a) == 0)
         {
            b |= 2;
         }
         b |= (int(param1.m) & 3) << 2;
         b |= (int(param1.v) & 3) << 4;
         return b;
      }

      public static function fromBits(param1:int) : Object
      {
         return {
            "k":(param1 & 1) != 0 ? 1 : 0,
            "a":(param1 & 2) != 0 ? 0 : 1,
            "m":(param1 >> 2) & 3,
            "v":(param1 >> 4) & 3,
            "r":0
         };
      }

      /** The distance a part travels, in tens of pixels: 0 means "its own size". */
      public static function toDist(param1:Object) : int
      {
         var r:Number = Number(param1.r);
         if(r <= 0)
         {
            return 0;
         }
         var v:int = int(Math.round(r / 10));
         return v < 1 ? 1 : (v > 1295 ? 1295 : v);
      }

      public static function fromDist(param1:int) : int
      {
         return param1 <= 0 ? 0 : param1 * 10;
      }

      public static function speedOf(param1:int) : Number
      {
         return SPEEDS[param1 < 0 || param1 >= SPEEDS.length ? 1 : param1];
      }

      public static function reachOf(param1:int) : Number
      {
         return REACH[param1 < 0 || param1 >= REACH.length ? 1 : param1];
      }

      /** One line for the editor: what this part does, in plain words. */
      public static function describe(param1:Object) : String
      {
         var out:String = "";
         if(int(param1.k) != 0)
         {
            out += "TOUCHING IT KILLS. ";
         }
         out += int(param1.a) != 0 ? (int(param1.m) != 0 ? "BOLTED DOWN, BUT STILL ON ITS TRACK. " : "BOLTED DOWN. ") : "FALLS IF LOOSE. ";
         var speed:String = int(param1.v) == 0 ? "SLOWLY" : int(param1.v) == 2 ? "QUICKLY" : "";
         if(int(param1.m) == MOVE_X)
         {
            out += "SLIDES " + speed + " SIDEWAYS";
         }
         else if(int(param1.m) == MOVE_Y)
         {
            out += "TRAVELS " + speed + " UP AND DOWN";
         }
         if(int(param1.m) != 0)
         {
            out += int(param1.r) > 0 ? " " + int(param1.r) + " PX" : " (TRACK IS ITS OWN WIDTH)";
         }
         return out;
      }
   }
}
