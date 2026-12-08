package
{
   import Levels.Level;
   import flash.display.DisplayObject;
   import flash.display.MovieClip;
   import flash.events.Event;

   /**
    * A level built in the editor: the same art and the same physics as the
    * game's own, assembled from the layout EditorState holds.
    *
    * Each block takes a clip from ArtFactory -- a real piece of a real level --
    * is put where the editor put it, and is handed to Level.CreateBodyAt with
    * the shape and physics its own level gives it, so a platform is as solid
    * and a spring as bouncy as in the level it came from.  Anything the base
    * class does by art (the spikes in Update, the goal, the camera) then works
    * on its own, because the art is the same art.
    */
   public class CustomLevel extends Level
   {
      public function CustomLevel()
      {
         super();
         this.Build(EditorState.layout);
      }

      private function Build(param1:Array) : void
      {
         var goal:MovieClip = null;
         var block:Object = EditorBlocks.ALL[0];
         var clip:MovieClip = null;
         var i:int = 0;
         while(i < param1.length)
         {
            var item:Object = param1[i];
            i++;
            var k:int = int(item.k);
            if(k < 0 || k >= EditorBlocks.ALL.length)
            {
               continue;
            }
            block = EditorBlocks.ALL[k];
            clip = ArtFactory.take(int(block.l),String(block.n));
            if(clip == null)
            {
               continue;
            }
            clip.x = Number(item.x);
            clip.y = Number(item.y);
            clip.rotation = Number(item.rot);
            addChild(clip);
            if(String(block.n) == "levelAim")
            {
               goal = clip;
            }
            else
            {
               this.CreateBodyAt(clip,String(block.t),Number(block.d),Number(block.f),Number(block.r),block.v as Array);
            }
         }
         if(goal == null)
         {
            goal = ArtFactory.take(1,"levelAim");
            if(goal != null)
            {
               goal.x = EditorState.goalX;
               goal.y = EditorState.goalY;
               addChild(goal);
            }
         }
         if(goal != null)
         {
            goal.stop();
            this.SetAim(goal);
         }
         this.SetStartPosition(EditorState.startX,EditorState.startY);
      }

      override public function Update(param1:Event) : void
      {
         super.Update(param1);
         if(this.playerBox.y > 900)
         {
            if(this.playerBox.IsLive())
            {
               PlayerDie();
            }
         }
      }
   }
}
