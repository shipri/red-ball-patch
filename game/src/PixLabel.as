package
{
   import flash.display.Sprite;
   import flash.text.TextField;
   import flash.text.TextFormat;

   /**
    * A line of text, as a display object the rest of the game can place.
    *
    * It is lettered in **Kronika**, the hand-drawn face the game itself is
    * written in -- the one on "Select level" and the pause menu -- so the
    * editor, the board and the replay bar read as part of the game rather than
    * as a tool bolted onto it.  `pixelScale` still means the same thing it
    * always did (1 for a caption, 2 for a heading), it just now picks a point
    * size instead of a block size.
    *
    * The text is laid out the way the old block lettering was: `x` is the left
    * edge, the centre or the right edge of the line, depending on the
    * alignment it was made with, so call sites place a label by its position
    * and not by its length.
    */
   public class PixLabel extends Sprite
   {
      private var field:TextField;
      private var label:String;
      private var pixelScale:Number;
      private var colour:uint;
      private var align:int;

      public static const LEFT:int = 0;
      public static const CENTER:int = 1;
      public static const RIGHT:int = 2;

      /** Point size of a caption: the game writes its hints at about this. */
      public static const CAPTION:int = 9;

      public function PixLabel(param1:String = "", param2:Number = 1, param3:uint = 0x241F1B, param4:int = 0)
      {
         super();
         this.label = param1 == null ? "" : param1;
         this.pixelScale = param2 > 0 && !isNaN(param2) ? param2 : 1;
         this.colour = param3;
         this.align = param4;
         this.field = new TextField();
         this.field.embedFonts = true;
         this.field.selectable = false;
         this.field.mouseEnabled = false;
         this.field.multiline = false;
         this.field.wordWrap = false;
         this.field.autoSize = "left";
         this.reletter();
         addChild(this.field);
      }

      public function get text() : String
      {
         return this.label;
      }

      public function set text(param1:String) : void
      {
         this.label = param1 == null ? "" : param1;
         this.reletter();
      }

      public function set colourOf(param1:uint) : void
      {
         if(param1 == this.colour)
         {
            return;
         }
         this.colour = param1;
         this.reletter();
      }

      /** Left edge, centre or right edge of the text, in this label's own x. */
      public function set alignTo(param1:int) : void
      {
         this.align = param1;
         this.place();
      }

      /** How wide the line came out, for sizing a button around it. */
      public function get lineWidth() : Number
      {
         var w:Number = this.field.textWidth;
         if(!(w > 0) || isNaN(w))
         {
            w = PixelText.measure(this.label,this.pixelScale);
         }
         // whatever the player says a line measures, it has to be a number a
         // box can be drawn around: a NaN here reaches the drawing calls and
         // a player stops dead on it
         if(!(w > 0) || isNaN(w))
         {
            var scale:Number = this.pixelScale > 0 && !isNaN(this.pixelScale) ? this.pixelScale : 1;
            w = Math.max(1,this.label.length * Math.round(CAPTION * scale * 0.62));
         }
         return w;
      }

      /** How wide a line of this text would be, without making a label for it. */
      public static function widthOf(param1:String, param2:Number = 1) : Number
      {
         var probe:PixLabel = new PixLabel(param1,param2);
         var w:Number = probe.lineWidth;
         return w;
      }

      /** How tall the line came out, for centring it in a box. */
      public function get lineHeight() : Number
      {
         var h:Number = this.field.height;
         if(isNaN(h) || h <= 0)
         {
            h = Math.round(CAPTION * this.pixelScale) + 3;
         }
         return h;
      }

      /**
       * Sit the line in the middle of a box `param1` tall whose top is this
       * label's y -- buttons do this rather than guess at a font's metrical
       * depth, which is what left text hanging off the bottom of them.
       */
      public function centreIn(param1:Number) : void
      {
         this.field.y = Math.round((param1 - this.lineHeight) / 2);
      }

      /** The face the game uses, at the size a caption wants. */
      public function format() : TextFormat
      {
         var t:TextFormat = new TextFormat();
         t.font = "Kronika";
         t.size = Math.round(CAPTION * this.pixelScale);
         t.color = this.colour;
         return t;
      }

      private function reletter() : void
      {
         // a field only takes its look from the format it is set with, so the
         // text is written again each time the look changes
         this.field.text = "";
         this.field.defaultTextFormat = this.format();
         this.field.text = this.label;
         this.place();
      }

      private function place() : void
      {
         var w:Number = this.field.textWidth;
         if(isNaN(w) || w <= 0)
         {
            w = PixelText.measure(this.label,this.pixelScale);
         }
         if(this.align == CENTER)
         {
            this.field.x = Math.round(-w / 2);
         }
         else if(this.align == RIGHT)
         {
            this.field.x = Math.round(-w);
         }
         else
         {
            this.field.x = 0;
         }
         this.field.y = 0;
      }
   }
}
