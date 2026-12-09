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
      public static const INK:uint = 0x241F1B;

      /** White panels, and the bone of a button at rest. */
      public static const PAPER:uint = 0xFFFFFF;
      public static const BONE:uint = 0xEDE7D8;
      public static const PICK:uint = 0xFFF0B8;
      public static const MINE:uint = 0xDCF3C4;

      /** The game's own greens and reds. */
      public static const GREEN:uint = 0x9BE04F;
      public static const RED:uint = 0xF4796B;
      public static const YELLOW:uint = 0xFFD34E;
      public static const SKY:uint = 0x8FD3FF;
      public static const MUTED:uint = 0x6E6A5E;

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
               return 0xF6F2E7;
            case 0x141C24:
               return 0xE9E3D4;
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
            case 0xFFC24A:
               return 0xB86A00;
            case 0x9BE86A:
               return 0x2E7D1B;
            case 0x7FD4FF:
               return 0x1B5FA8;
            case 0xFF7B72:
            case 0xFF6B6B:
               return 0xB3261B;
            case 0x4FC3F7:
               return 0x1B5FA8;
         }
         return param1;
      }

      /**
       * A button: a rounded slab of colour inside ink, with a lighter lip
       * along the top so it looks pressed out of the page like the game's own.
       */
      public static function chip(param1:Graphics, param2:Number, param3:Number, param4:uint, param5:Number = 3) : void
      {
         var h:Number = param3;
         var w:Number = param2;
         param1.lineStyle(2,INK,1);
         param1.beginFill(param4,1);
         param1.drawRoundRect(1,1,w - 2,h - 2,param5,param5);
         param1.endFill();
         param1.lineStyle(0,0,0);
         param1.beginFill(0xFFFFFF,0.45);
         param1.drawRoundRect(3,2.5,w - 6,Math.max(1,h * 0.28),param5 * 0.6,param5 * 0.6);
         param1.endFill();
      }

      /** A panel: white, rounded, and outlined in ink like the pause screen. */
      public static function plate(param1:Graphics, param2:Number, param3:Number, param4:Number, param5:Number, param6:Number = 12, param7:uint = PAPER, param8:Number = 4) : void
      {
         param1.lineStyle(param8,INK,1);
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
