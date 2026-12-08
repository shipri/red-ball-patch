package
{
   import flash.display.Shape;
   import flash.display.Sprite;

   /**
    * Pixel text, as a display object: PixelText's rectangles in a shape the
    * label owns, so a label can be re-lettered without being rebuilt.
    */
   public class PixLabel extends Sprite
   {
      private var shape:Shape;
      private var label:String;
      private var pixelScale:Number;
      private var colour:uint;
      private var align:int;

      public static const LEFT:int = 0;
      public static const CENTER:int = 1;
      public static const RIGHT:int = 2;

      public function PixLabel(param1:String = "", param2:Number = 1, param3:uint = 0xFFFFFF, param4:int = 0)
      {
         super();
         this.shape = new Shape();
         addChild(this.shape);
         this.label = param1;
         this.pixelScale = param2;
         this.colour = param3;
         this.align = param4;
         this.redraw();
      }

      public function get text() : String
      {
         return this.label;
      }

      public function set text(param1:String) : void
      {
         this.label = param1 == null ? "" : param1;
         this.redraw();
      }

      public function set colourOf(param1:uint) : void
      {
         this.colour = param1;
         this.redraw();
      }

      /** Left edge, centre or right edge of the text, in this label's own x. */
      public function set alignTo(param1:int) : void
      {
         this.align = param1;
         this.redraw();
      }

      private function redraw() : void
      {
         this.shape.graphics.clear();
         PixelText.draw(this.shape.graphics,this.label,0,0,this.pixelScale,this.colour);
         var w:Number = PixelText.measure(this.label,this.pixelScale);
         if(this.align == CENTER)
         {
            this.shape.x = -w / 2;
         }
         else if(this.align == RIGHT)
         {
            this.shape.x = -w;
         }
         else
         {
            this.shape.x = 0;
         }
      }
   }
}
