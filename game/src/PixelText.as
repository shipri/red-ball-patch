package
{
   import flash.display.Graphics;

   /**
    * A 5x7 pixel font, drawn as little rectangles.
    *
    * The game itself is pixelated art with no text font of its own -- every
    * label in it is baked into a movieclip -- so the editor draws its own
    * labels the same blocky way rather than in whatever face the player
    * happens to have: `draw` fills one rectangle per run of pixels, scaled up
    * by whole numbers, so at every zoom the text keeps square pixels and the
    * same shape on every machine.
    */
   public class PixelText
   {
      public static const GLYPH_W:int = 5;
      public static const GLYPH_H:int = 7;
      /** A character's step including the one pixel of space after it. */
      public static const ADVANCE:int = 6;

      private static var table:Object = buildTable();

      private static function buildTable() : Object
      {
         var t:Object = {};
         t[" "] = "...../...../...../...../...../...../.....";
         t["!"] = "..#../..#../..#../..#../..#../...../..#..";
         t['"'] = ".#.#./.#.#./...../...../...../...../.....";
         t["#"] = ".#.#./.#.#./#####/.#.#./#####/.#.#./.#.#.";
         t["$"] = "..#../.####/#.#../.###./..#.#/####./..#..";
         t["%"] = "##..#/##..#/...#./..#../.#.../#..##/#..##";
         t["&"] = ".##../#..#./#.#../.#.../#.#.#/#..#./.##.#";
         t["'"] = "..#../..#../...../...../...../...../.....";
         t["("] = "...#./..#../.#.../.#.../.#.../..#../...#.";
         t[")"] = ".#.../..#../...#./...#./...#./..#../.#...";
         t["*"] = "...../#.#.#/.###./#####/.###./#.#.#/.....";
         t["+"] = "...../..#../..#../#####/..#../..#../.....";
         t[","] = "...../...../...../...../..#../..#../.#...";
         t["-"] = "...../...../...../#####/...../...../.....";
         t["."] = "...../...../...../...../...../.##../.##..";
         t["/"] = "....#/...#./...#./..#../.#.../.#.../#....";
         t["0"] = ".###./#...#/#..##/#.#.#/##..#/#...#/.###.";
         t["1"] = "..#../.##../..#../..#../..#../..#../.###.";
         t["2"] = ".###./#...#/....#/...#./..#../.#.../#####";
         t["3"] = "####./....#/....#/.###./....#/....#/####.";
         t["4"] = "...#./..##./.#.#./#..#./#####/...#./...#.";
         t["5"] = "#####/#..../####./....#/....#/#...#/.###.";
         t["6"] = "..##./.#.../#..../####./#...#/#...#/.###.";
         t["7"] = "#####/....#/...#./..#../.#.../.#.../.#...";
         t["8"] = ".###./#...#/#...#/.###./#...#/#...#/.###.";
         t["9"] = ".###./#...#/#...#/.####/....#/...#./.##..";
         t[":"] = "...../.##../.##../...../.##../.##../.....";
         t[";"] = "...../.##../.##../...../.##../.##../.#...";
         t["<"] = "...#./..#../.#.../#..../.#.../..#../...#.";
         t["="] = "...../...../#####/...../#####/...../.....";
         t[">"] = ".#.../..#../...#./....#/...#./..#../.#...";
         t["?"] = ".###./#...#/....#/...#./..#../...../..#..";
         t["@"] = ".###./#...#/#.###/#.#.#/#.###/#..../.###.";
         t["A"] = ".###./#...#/#...#/#####/#...#/#...#/#...#";
         t["B"] = "####./#...#/#...#/####./#...#/#...#/####.";
         t["C"] = ".###./#...#/#..../#..../#..../#...#/.###.";
         t["D"] = "####./#...#/#...#/#...#/#...#/#...#/####.";
         t["E"] = "#####/#..../#..../####./#..../#..../#####";
         t["F"] = "#####/#..../#..../####./#..../#..../#....";
         t["G"] = ".###./#...#/#..../#.###/#...#/#...#/.###.";
         t["H"] = "#...#/#...#/#...#/#####/#...#/#...#/#...#";
         t["I"] = "#####/..#../..#../..#../..#../..#../#####";
         t["J"] = "..###/...#./...#./...#./...#./#..#./.##..";
         t["K"] = "#...#/#..#./#.#../##.../#.#../#..#./#...#";
         t["L"] = "#..../#..../#..../#..../#..../#..../#####";
         t["M"] = "#...#/##.##/#.#.#/#...#/#...#/#...#/#...#";
         t["N"] = "#...#/##..#/#.#.#/#..##/#...#/#...#/#...#";
         t["O"] = ".###./#...#/#...#/#...#/#...#/#...#/.###.";
         t["P"] = "####./#...#/#...#/####./#..../#..../#....";
         t["Q"] = ".###./#...#/#...#/#...#/#.#.#/#..#./.##.#";
         t["R"] = "####./#...#/#...#/####./#.#../#..#./#...#";
         t["S"] = ".####/#..../#..../.###./....#/....#/####.";
         t["T"] = "#####/..#../..#../..#../..#../..#../..#..";
         t["U"] = "#...#/#...#/#...#/#...#/#...#/#...#/.###.";
         t["V"] = "#...#/#...#/#...#/#...#/#...#/.#.#./..#..";
         t["W"] = "#...#/#...#/#...#/#.#.#/#.#.#/##.##/#...#";
         t["X"] = "#...#/#...#/.#.#./..#../.#.#./#...#/#...#";
         t["Y"] = "#...#/#...#/.#.#./..#../..#../..#../..#..";
         t["Z"] = "#####/....#/...#./..#../.#.../#..../#####";
         t["["] = ".###./.#.../.#.../.#.../.#.../.#.../.###.";
         t["]"] = ".###./...#./...#./...#./...#./...#./.###.";
         t["_"] = "...../...../...../...../...../...../#####";
         t["|"] = "..#../..#../..#../..#../..#../..#../..#..";
         t["^"] = "..#../.#.#./#...#/...../...../...../.....";
         t["~"] = "...../...../.##.#/#..#./...../...../.....";
         t["\\"] = "#..../.#.../.#.../..#../...#./...#./....#";
         t["{"] = "..##./.#.../.#.../##.../.#.../.#.../..##.";
         t["}"] = ".##../...#./...#./...##/...#./...#./.##..";
         return t;
      }

      /** How many pixels wide `text` is, before scaling. */
      public static function measure(param1:String, param2:Number = 1) : Number
      {
         var n:int = param1.length;
         if(n < 1)
         {
            return 0;
         }
         return (n * ADVANCE - 1) * param2;
      }

      public static function height(param1:Number = 1) : Number
      {
         return GLYPH_H * param2;
      }

      /**
       * Draw `text` at `x`,`y` (its top left) into `g`.  The caller opens and
       * closes no fill: this does it, in `color`.
       */
      public static function draw(param1:Graphics, param2:String, param3:Number, param4:Number, param5:Number, param6:uint) : void
      {
         var g:Graphics = param1;
         g.beginFill(param6);
         var cx:Number = param3;
         var i:int = 0;
         while(i < param2.length)
         {
            var glyph:String = table[param2.charAt(i).toUpperCase()];
            if(glyph == null)
            {
               glyph = table["?"];
            }
            var row:int = 0;
            while(row < GLYPH_H)
            {
               var line:String = glyph.substr(row * 6,5);
               var col:int = 0;
               while(col < GLYPH_W)
               {
                  if(line.charAt(col) == "#")
                  {
                     var run:int = 0;
                     while(col + run < GLYPH_W && line.charAt(col + run) == "#")
                     {
                        run++;
                     }
                     g.drawRect(cx + col * param5,param4 + row * param5,run * param5,param5);
                     col += run;
                  }
                  else
                  {
                     col++;
                  }
               }
               row++;
            }
            cx += ADVANCE * param5;
            i++;
         }
         g.endFill();
      }

      /** `text`, cut down to the most characters that fit in `param4` pixels. */
      public static function fit(param1:String, param2:Number, param3:Number) : String
      {
         if(measure(param1,param3) <= param2)
         {
            return param1;
         }
         var s:String = param1;
         while(s.length > 1 && measure(s + "...",param3) > param2)
         {
            s = s.substr(0,s.length - 1);
         }
         return s + "...";
      }
   }
}
