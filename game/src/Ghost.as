package
{
   import flash.display.Shape;
   import flash.display.Sprite;

   /**
    * A rival's ball: where a recorded run had it, drawn as a disc in that run's
    * colour with the runner's name over it.
    *
    * It is a child of the level, so it moves with the camera like everything
    * else in the world, and it is only ever a picture: the run it shows is
    * read from a recording, never simulated.
    */
   public class Ghost extends Sprite
   {
      private var disc:Shape;
      private var tag:PixLabel;

      public function Ghost(param1:String, param2:uint)
      {
         super();
         this.name = "ghost";
         this.disc = new Shape();
         this.disc.graphics.beginFill(param2,0.22);
         this.disc.graphics.drawCircle(0,0,19);
         this.disc.graphics.endFill();
         this.disc.graphics.beginFill(param2,0.6);
         this.disc.graphics.drawCircle(0,0,12);
         this.disc.graphics.endFill();
         addChild(this.disc);

         var text:String = String(param1 == null ? "?" : param1).toUpperCase();
         this.tag = new PixLabel(PixelText.fit(text,110,1),1,param2,PixLabel.CENTER);
         this.tag.name = "ghostTag";
         this.tag.y = -36;
         addChild(this.tag);
      }

      /** Put the disc where the run had the ball, and say whose it is. */
      public function moveTo(param1:Number, param2:Number) : void
      {
         this.x = param1;
         this.y = param2;
      }

      public function setLabel(param1:String) : void
      {
         this.tag.text = PixelText.fit(String(param1).toUpperCase(),110,1);
      }
   }
}
