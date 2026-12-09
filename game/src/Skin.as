package
{
   import flash.display.Graphics;

   /**
    * The look of the game, as far as this patch draws anything.
    *
    * Red Ball is flat colour inside thick black ink: white panels with rounded
    * corners, grass-green buttons, red for anything that bites, yellow for a
    * heading, and everything lettered in its own hand-drawn face.  The screens
    * this patch adds were drawn in a dark tool palette; this puts them in the
    * game's own, without moving a single thing the player clicks.
    */
   public class Skin
   {
      /** Near-black, the colour the game outlines everything in. */
      public static var INK:uint = 0x241F1B;

      /**
       * The line round a panel or a button.
       *
       * The same as the ink in the light look, where a black edge on white
       * paper is the whole style.  In the dark look a near-white edge on a
       * dark board reads as a bright wire round every chip, so the edge drops
       * to a slate that still separates a button from what is behind it.
       */
      public static var EDGE:uint = 0x241F1B;

      /** White panels, and the bone of a button at rest. */
      public static var PAPER:uint = 0xFFFFFF;
      public static var BONE:uint = 0xEDE7D8;
      public static var PICK:uint = 0xFFF0B8;
      public static var MINE:uint = 0xDCF3C4;
      public static var ROW_ALT:uint = 0xF3EFE3;

      /** The game's own greens and reds. */
      public static var GREEN:uint = 0x9BE04F;
      public static var RED:uint = 0xF4796B;
      public static var YELLOW:uint = 0xFFD34E;
      public static var SKY:uint = 0x8FD3FF;
      public static var MUTED:uint = 0x6E6A5E;

      /**
       * Which way round the colours go.
       *
       * The same names everywhere -- panel, ink, muted -- so a screen drawn
       * once is drawn in either look without knowing which it is: light is
       * paper and ink, dark is the dark tool board the patch started on, with
       * the ink turned pale.  A screen built after this changes gets the new
       * look; the screens that are open are rebuilt by whoever asked.
       */
      public static function applyTheme(param1:String) : void
      {
         if(param1 == "dark")
         {
            INK = 0xE9EEF2;
            PAPER = 0x1B2731;
            BONE = 0x111A21;
            ROW_ALT = 0x16212A;
            PICK = 0x3C4A22;
            MINE = 0x24351C;
            MUTED = 0x8FA3B0;
            EDGE = 0x51677A;
            GREEN = 0x6FB63C;
            RED = 0xB8453A;
            YELLOW = 0xD3A62F;
            SKY = 0x0E141A;
            return;
         }
         INK = 0x241F1B;
         PAPER = 0xFFFFFF;
         BONE = 0xEDE7D8;
         ROW_ALT = 0xF3EFE3;
         PICK = 0xFFF0B8;
         MINE = 0xDCF3C4;
         MUTED = 0x6E6A5E;
         EDGE = 0x241F1B;
         GREEN = 0x9BE04F;
         RED = 0xF4796B;
         YELLOW = 0xFFD34E;
         SKY = 0x8FD3FF;
      }

      /** Whether the dark look is on, for anything that has to know. */
      public static function dark() : Boolean
      {
         return PAPER != 0xFFFFFF;
      }

      /**
       * The fill a button asks for, in the game's colours.
       *
       * Call sites still say what a button *means* -- plain, on, play, wipe --
       * in the numbers they were written with; this is where that meaning
       * becomes a colour, so the whole patch restyles from one place.
       */
      public static function of(param1:uint) : uint
      {
         switch(param1)
         {
            case 0x1E2A33:
            case 0x16212A:
            case 0x14212B:
               return PAPER;
            case 0x141B21:
            case 0x1B2731:
            case 0x1B2A35:
            case 0x2A3946:
               return BONE;
            case 0x1B6B36:
            case 0x1B5B7A:
            case 0x255B7A:
            case 0x2F7E96:
            case 0x2E5B75:
               return GREEN;
            case 0x8C2B2B:
            case 0x5A2A2A:
            case 0x7A2B25:
            case 0x3A1E1E:
            case 0x33202A:
               return RED;
            case 0x24313C:
            case 0x3A2E1E:
               return YELLOW;
            case 0x14251F:
               return MINE;
            case 0x1E3A46:
               return PICK;
            // the old chrome: panels and strips, and the ink between them
            case 0x0A0E12:
               return SKY;
            case 0x121A21:
            case 0x0E141A:
            case 0x0E1A22:
            case 0x101820:
               return PAPER;
            case 0x0E151B:
               return ROW_ALT;
            case 0x141C24:
               return BONE;
            case 0x22303C:
            case 0x2E4453:
               return INK;
            case 0x05070A:
            case 0x05080B:
               return PAPER;
         }
         return param1;
      }

      /** A text colour that reads on paper: the old light inks, darkened. */
      public static function ink(param1:uint) : uint
      {
         switch(param1)
         {
            case 0xE8EEF2:
            case 0xF2F6F8:
            case 0xE0E6EC:
            case 0xE8F6EC:
            case 0xDDE6EC:
            case 0xFFFFFF:
               return INK;
            case 0x7F8F9C:
            case 0x62808F:
            case 0x6E7F8C:
            case 0x4F6A7A:
            case 0x8FA3B0:
            case 0x9FC7D8:
               return MUTED;
            // the accents were darkened so they would read on white paper;
            // on the dark board the pale ink is what reads, so it stays
            case 0xFFC24A:
               return dark() ? 0xFFC24A : 0xB86A00;
            case 0x9BE86A:
               return dark() ? 0x9BE86A : 0x2E7D1B;
            case 0x7FD4FF:
               return dark() ? 0x7FD4FF : 0x1B5FA8;
            case 0xFF7B72:
            case 0xFF6B6B:
               return dark() ? 0xFF9A92 : 0xB3261B;
            case 0x4FC3F7:
               return dark() ? 0x7FD4FF : 0x1B5FA8;
         }
         return param1;
      }

      /**
       * A button: a rounded slab of colour inside ink, with a lighter lip
       * along the top so it looks pressed out of the page like the game's own.
       */
      public static function chip(param1:Graphics, param2:Number, param3:Number, param4:uint, param5:Number = 3) : void
      {
         // the drawing itself is guarded: a player that refuses one of these
         // numbers must not take the screen with it, and what it refused is
         // written down where a report can be read
         try
         {
            chipDraw(param1,param2,param3,param4,param5);
         }
         catch(e:Error)
         {
            Diag.note("chip " + Math.round(param2) + "x" + Math.round(param3) + " " + param4.toString(16));
            Diag.fail("chip",e);
         }
      }

      private static function chipDraw(param1:Graphics, param2:Number, param3:Number, param4:uint, param5:Number = 3) : void
      {
         // a chip is drawn from numbers, and a player throws on a NaN in one:
         // a caller that hands over nothing sensible gets a chip anyway
         var w:Number = param2 > 0 && !isNaN(param2) ? param2 : 12;
         var h:Number = param3 > 0 && !isNaN(param3) ? param3 : 12;
         if(param5 < 0 || isNaN(param5))
         {
            param5 = 3;
         }
         var light:Boolean = brightness(param4) > 0.72;
         // on the dark board a full white grade is a bar of light; a third of
         // it still rounds a button off but no longer shouts
         var shine:Number = dark() ? 0.3 : 1;
         param1.lineStyle(2,EDGE,1);
         param1.beginFill(light ? shade(param4,0.9) : param4,1);
         param1.drawRoundRect(1,1,w - 2,h - 2,param5,param5);
         param1.endFill();

         param1.lineStyle(0,0,0);
         if(light)
         {
            // a pale button cannot shine with white on white, so it is lit
            // from the other way round: the colour stays, the lower half is
            // laid under a shade, and a bright lens sits across the top
            param1.beginFill(shade(param4,0.86),0.6);
            param1.drawRoundRect(2,Math.round((h - 2) * 0.52),w - 4,Math.max(3,(h - 4) * 0.46),param5,param5);
            param1.endFill();
            param1.beginFill(0xFFFFFF,0.45 * shine);
            param1.drawRoundRect(3,2,w - 6,Math.max(3,(h - 4) * 0.4),param5 * 0.8,param5 * 0.8);
            param1.endFill();
            param1.beginFill(0xFFFFFF,0.35 * shine);
            param1.drawRect(4,Math.round((h - 2) * 0.5),w - 8,1);
            param1.endFill();
         }
         else
         {
            // the shine: a fat band of light across the top and a softer one on
            // the left, so a button looks like a painted sticker rather than a
            // flat rectangle
            param1.beginFill(0xFFFFFF,0.55 * shine);
            param1.drawRoundRect(3,2,w - 6,Math.max(3,(h - 4) * 0.42),param5 * 0.8,param5 * 0.8);
            param1.endFill();
            param1.beginFill(0xFFFFFF,0.3 * shine);
            param1.drawRoundRect(4,2.5,Math.max(3,(w - 10) * 0.5),Math.max(2,(h - 5) * 0.24),param5 * 0.6,param5 * 0.6);
            param1.endFill();
         }
      }

      /** How bright a colour is, 0 (black) to 1 (white). */
      public static function brightness(param1:uint) : Number
      {
         var r:Number = (param1 >> 16 & 0xFF) / 255;
         var g:Number = (param1 >> 8 & 0xFF) / 255;
         var b:Number = (param1 & 0xFF) / 255;
         return 0.3 * r + 0.59 * g + 0.11 * b;
      }

      /** The same colour, taken down towards the ink by `param2` (0..1). */
      public static function shade(param1:uint, param2:Number) : uint
      {
         var r:int = int((param1 >> 16 & 0xFF) * param2);
         var g:int = int((param1 >> 8 & 0xFF) * param2);
         var b:int = int((param1 & 0xFF) * param2);
         return r << 16 | g << 8 | b;
      }

      public static function plate(param1:Graphics, param2:Number, param3:Number, param4:Number, param5:Number, param6:Number = 12, param7:uint = 0, param8:Number = 4) : void
      {
         if(param7 == 0)
         {
            // the panel colour, whatever the theme has made it
            param7 = PAPER;
         }
         param1.lineStyle(param8,EDGE,1);
         param1.beginFill(param7,1);
         param1.drawRoundRect(param2 + param8 / 2,param3 + param8 / 2,param4 - param8,param5 - param8,param6,param6);
         param1.endFill();
      }

      /** A plain rectangle, no line of its own. */
      public static function rect(param1:Graphics, param2:Number, param3:Number, param4:Number, param5:Number, param6:uint, param7:Number = 1) : void
      {
         param1.beginFill(param6,param7);
         param1.drawRect(param2,param3,param4,param5);
         param1.endFill();
      }

      /** A dim behind a panel, keeping the level around it in view. */
      public static function scrim(param1:Graphics, param2:Number, param3:Number) : void
      {
         rect(param1,0,0,param2,param3,0x0B1620,0.35);
      }

      /** A line in ink, `param5` pixels thick. */
      public static function rule(param1:Graphics, param2:Number, param3:Number, param4:Number, param5:Number, param6:Number = 2) : void
      {
         param1.lineStyle(0,0,0);
         param1.beginFill(param5,1);
         param1.drawRect(param2,param3,param4,param6);
         param1.endFill();
      }
   }
}
