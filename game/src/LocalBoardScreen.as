package
{
   import flash.display.Shape;
   import flash.display.Sprite;
   import flash.events.MouseEvent;

   /**
    * The board of a map that was never published.
    *
    * There is no board to ask for: nobody else has this map, so the only times
    * it can have are the ones this machine kept.  It says that in one line,
    * and shows the best time there is.
    */
   public class LocalBoardScreen extends Sprite
   {
      private static const W:int = 550;
      private static const H:int = 400;
      private static const TITLE_H:int = 42;

      public function LocalBoardScreen(param1:String, param2:String, param3:String, param4:Function)
      {
         super();
         var bg:Shape = new Shape();
         Skin.rect(bg.graphics,0,0,W,H,Skin.SKY);
         Skin.rect(bg.graphics,0,0,W,TITLE_H - 2,Skin.PAPER);
         Skin.rule(bg.graphics,0,TITLE_H - 2,W,Skin.INK,2);
         addChild(bg);

         var paper:Shape = new Shape();
         Skin.plate(paper.graphics,4,44,W - 8,H - 96,14);
         addChild(paper);

         var title:PixLabel = new PixLabel("LOCAL BOARD",2,Skin.INK);
         title.x = 14;
         title.y = 0;
         title.centreIn(TITLE_H - 2);
         addChild(title);

         var who:PixLabel = new PixLabel(PixelText.fit("THIS MACHINE ONLY",300,1),1,Skin.MUTED,PixLabel.RIGHT);
         who.x = W - 14;
         who.y = 0;
         who.centreIn(TITLE_H - 2);
         addChild(who);

         var name:String = param1 == null ? "" : param1.toUpperCase();
         var line:PixLabel = new PixLabel(PixelText.fit(name.length > 0 ? name : "THIS MAP",480,1),1,Skin.MUTED);
         line.x = 18;
         line.y = 54;
         addChild(line);

         var rule:Shape = new Shape();
         Skin.rule(rule.graphics,16,76,W - 32,Skin.INK,1);
         addChild(rule);

         var best:int = Records.best(param2);
         var row:Shape = new Shape();
         Skin.rect(row.graphics,14,88,W - 28,28,Skin.PAPER);
         addChild(row);

         var rank:PixLabel = new PixLabel("1",1,Skin.MUTED);
         rank.x = 24;
         rank.y = 96;
         addChild(rank);

         var you:String = Profile.hasName() ? Profile.getName().toUpperCase() : "YOU";
         var whoLabel:PixLabel = new PixLabel(PixelText.fit(you,300,1),1,Skin.INK);
         whoLabel.x = 56;
         whoLabel.y = 96;
         addChild(whoLabel);

         var timeLabel:PixLabel = new PixLabel(best > 0 ? Replay.clock(best) : "--:--.---",1,best > 0 ? Skin.ink(0x9BE86A) : Skin.MUTED,PixLabel.RIGHT);
         timeLabel.x = W - 24;
         timeLabel.y = 96;
         addChild(timeLabel);

         var why:PixLabel = new PixLabel(PixelText.fit("A MAP THAT IS NOT PUBLISHED HAS NO BOARD ANYBODY ELSE CAN SEE: ITS TIMES ARE KEPT HERE, WITH THE MAP",W - 32,1),1,Skin.MUTED);
         why.x = 18;
         why.y = 132;
         addChild(why);

         var how:PixLabel = new PixLabel(PixelText.fit("PUBLISH IT FROM THE LEVEL CODE SCREEN AND EVERY RUN ON IT LANDS ON ONE BOARD",W - 32,1),1,Skin.MUTED);
         how.x = 18;
         how.y = 150;
         addChild(how);

         var close:Sprite = new Sprite();
         var g:Shape = new Shape();
         Skin.chip(g.graphics,94,26,Skin.of(0x1E2A33),4);
         close.addChild(g);
         var cl:PixLabel = new PixLabel("CLOSE",1,Skin.INK,PixLabel.CENTER);
         cl.x = 47;
         cl.centreIn(26);
         close.addChild(cl);
         close.x = 442;
         close.y = 352;
         close.name = "close";
         close.buttonMode = true;
         close.mouseChildren = false;
         close.addEventListener(MouseEvent.CLICK,function(param1:MouseEvent):void
         {
            if(param4 != null)
            {
               param4();
            }
            if(close.parent != null)
            {
               close.parent.removeChild(close);
            }
         });
         addChild(close);
      }
   }
}
