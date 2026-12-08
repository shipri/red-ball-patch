package
{
   import flash.display.Shape;
   import flash.display.Sprite;
   import flash.events.Event;
   import flash.events.MouseEvent;

   /**
    * The controls of a watched run, over the game: play and pause, step a
    * sample, drag through the run, and the keys the player held at that point.
    *
    * It is a child of Game rather than of the level, so it stays still while
    * the level drifts under the camera.  Everything it shows it reads from
    * Replay once a frame, which keeps the transport and the picture one thing.
    */
   public class ReplayBar extends Sprite
   {
      private static const W:int = 550;
      private static const TOP:int = 362;
      private static const TRACK_X:Number = 116;
      private static const TRACK_W:Number = 270;
      private static const TRACK_Y:Number = 386;

      private var host:Game;
      private var fill:Shape;
      private var knob:Shape;
      private var playLabel:PixLabel;
      private var nameLabel:PixLabel;
      private var clockLabel:PixLabel;
      private var keys:Array = [];
      private var dragging:Boolean = false;
      private var shownClock:String = "";
      private var shownName:String = "";
      private var shownPlaying:int = -1;
      private var shownMask:int = -1;

      public function ReplayBar(param1:Game)
      {
         super();
         this.host = param1;
         this.name = "replayBar";
         this.draw();
         addEventListener(Event.ENTER_FRAME,this.step);
         addEventListener(Event.REMOVED_FROM_STAGE,this.gone);
         if(Preloader.stageLink != null)
         {
            Preloader.stageLink.addEventListener(MouseEvent.MOUSE_MOVE,this.pointerMoved);
            Preloader.stageLink.addEventListener(MouseEvent.MOUSE_UP,this.pointerUp);
         }
      }

      private function draw() : void
      {
         var self:ReplayBar = this;
         var bg:Shape = new Shape();
         bg.graphics.beginFill(0x05070A,0.88);
         bg.graphics.drawRect(0,TOP,W,400 - TOP);
         bg.graphics.endFill();
         bg.graphics.beginFill(0x22303C);
         bg.graphics.drawRect(0,TOP,W,1);
         bg.graphics.endFill();
         addChild(bg);

         this.nameLabel = new PixLabel("",1,0x7FD4FF);
         this.nameLabel.name = "replayName";
         this.nameLabel.x = 8;
         this.nameLabel.y = TOP + 5;
         addChild(this.nameLabel);

         this.chip("replayPlay",8,TOP + 20,52,16,"PAUSE",0x1E2A33,function():void
         {
            if(Replay.playing)
            {
               Replay.pause();
            }
            else
            {
               Replay.unpause();
            }
         });
         this.chip("replayBack",64,TOP + 20,20,16,"<",0x1E2A33,function():void
         {
            Replay.stepBy(-1);
         });
         this.chip("replayStep",88,TOP + 20,20,16,">",0x1E2A33,function():void
         {
            Replay.stepBy(1);
         });
         this.playLabel = this.labelOf(this.getChildByName("replayPlay"));

         // the run, as a line to drag
         var track:Shape = new Shape();
         track.graphics.beginFill(0x1B2731);
         track.graphics.drawRect(TRACK_X,TRACK_Y - 2,TRACK_W,9);
         track.graphics.endFill();
         addChild(track);

         this.fill = new Shape();
         addChild(this.fill);

         this.knob = new Shape();
         this.knob.name = "replayKnob";
         this.knob.graphics.beginFill(0x7FD4FF);
         this.knob.graphics.drawRect(-3,TRACK_Y - 6,7,15);
         this.knob.graphics.endFill();
         addChild(this.knob);

         var grab:Sprite = new Sprite();
         grab.name = "replayTrack";
         grab.graphics.beginFill(0xFFFFFF,0.001);
         grab.graphics.drawRect(TRACK_X,TRACK_Y - 8,TRACK_W,21);
         grab.graphics.endFill();
         addChild(grab);
         grab.addEventListener(MouseEvent.MOUSE_DOWN,this.trackDown);

         this.clockLabel = new PixLabel("",1,0xE8EEF2);
         this.clockLabel.name = "replayClock";
         this.clockLabel.x = 394;
         this.clockLabel.y = TOP + 21;
         addChild(this.clockLabel);

         // the run's keys, top right: the three the game is played with
         this.keys.push(this.keyChip("keyUp","^",524,28));
         this.keys.push(this.keyChip("keyLeft","<",524,46));
         this.keys.push(this.keyChip("keyRight",">",524,64));

         this.chip("replayExit",528,4,18,18,"X",0x3A1E1E,function():void
         {
            if(self.host != null)
            {
               self.host.exitReplay();
            }
         });
      }

      private function keyChip(param1:String, param2:String, param3:Number, param4:Number) : Object
      {
         var s:Sprite = new Sprite();
         s.name = param1;
         var bg:Shape = new Shape();
         s.addChild(bg);
         var l:PixLabel = new PixLabel(param2,1,0x6E7F8C,PixLabel.CENTER);
         l.x = 9;
         l.y = 4;
         s.addChild(l);
         s.x = param3;
         s.y = param4;
         addChild(s);
         var out:Object = {"bg":bg,"sprite":s,"on":false};
         this.redrawKey(out,false);
         return out;
      }

      private function redrawKey(param1:Object, param2:Boolean) : void
      {
         var bg:Shape = param1.bg as Shape;
         bg.graphics.clear();
         bg.graphics.beginFill(param2 ? 0x9BE86A : 0x141C24);
         bg.graphics.drawRect(0,0,18,16);
         bg.graphics.endFill();
         bg.graphics.beginFill(param2 ? 0x9BE86A : 0x2A3946);
         bg.graphics.drawRect(0,0,18,1);
         bg.graphics.endFill();
         param1.on = param2;
      }

      private function chip(param1:String, param2:Number, param3:Number, param4:Number, param5:Number, param6:String, param7:uint, param8:Function) : Sprite
      {
         var s:Sprite = new Sprite();
         s.name = param1;
         var g:Shape = new Shape();
         g.graphics.beginFill(param7);
         g.graphics.drawRect(0,0,param4,param5);
         g.graphics.endFill();
         g.graphics.beginFill(0xFFFFFF,0.06);
         g.graphics.drawRect(0,0,param4,1);
         g.graphics.endFill();
         s.addChild(g);
         var l:PixLabel = new PixLabel(param6,1,0xE8EEF2,PixLabel.CENTER);
         l.x = Math.round(param4 / 2);
         l.y = Math.round((param5 - 7) / 2);
         l.name = "label";
         s.addChild(l);
         s.x = param2;
         s.y = param3;
         addChild(s);
         s.addEventListener(MouseEvent.CLICK,function(param1:MouseEvent):void
         {
            param8();
         });
         return s;
      }

      private function labelOf(param1:Object) : PixLabel
      {
         var s:Sprite = param1 as Sprite;
         if(s == null)
         {
            return null;
         }
         return s.getChildByName("label") as PixLabel;
      }

      /** Where in the track a stage x is, as 0 to 1. */
      private function fractionAt(param1:Number) : Number
      {
         var f:Number = (param1 - TRACK_X) / TRACK_W;
         if(f < 0)
         {
            f = 0;
         }
         if(f > 1)
         {
            f = 1;
         }
         return f;
      }

      private function stageXOf(param1:MouseEvent) : Number
      {
         var x:Number = param1.stageX;
         if(isNaN(x))
         {
            x = Preloader.stageLink == null ? 0 : Preloader.stageLink.mouseX;
         }
         return x;
      }

      private function trackDown(param1:MouseEvent) : void
      {
         this.dragging = true;
         Replay.pause();
         Replay.seekFrac(this.fractionAt(this.stageXOf(param1)));
      }

      private function pointerMoved(param1:MouseEvent) : void
      {
         if(!this.dragging)
         {
            return;
         }
         Replay.seekFrac(this.fractionAt(this.stageXOf(param1)));
      }

      private function pointerUp(param1:MouseEvent) : void
      {
         this.dragging = false;
      }

      private function gone(param1:Event) : void
      {
         removeEventListener(Event.ENTER_FRAME,this.step);
         if(Preloader.stageLink != null)
         {
            Preloader.stageLink.removeEventListener(MouseEvent.MOUSE_MOVE,this.pointerMoved);
            Preloader.stageLink.removeEventListener(MouseEvent.MOUSE_UP,this.pointerUp);
         }
      }

      /** Once a frame: the transport's place, the clock, the keys, the knob. */
      private function step(param1:Event) : void
      {
         if(!Replay.isWatching())
         {
            return;
         }
         var playing:int = Replay.playing ? 1 : 0;
         if(playing != this.shownPlaying)
         {
            this.shownPlaying = playing;
            if(this.playLabel != null)
            {
               this.playLabel.text = playing == 1 ? "PAUSE" : "PLAY";
            }
         }

         var f:Number = Replay.progress();
         this.knob.x = TRACK_X + f * TRACK_W;
         this.fill.graphics.clear();
         this.fill.graphics.beginFill(0x2E5B75);
         this.fill.graphics.drawRect(TRACK_X,TRACK_Y - 2,f * TRACK_W,9);
         this.fill.graphics.endFill();

         var clock:String = Replay.clock(Replay.playMs) + "/" + Replay.clock(int(Replay.end())) + "  " + String(Replay.index() + 1) + "/" + String(Replay.total());
         if(clock != this.shownClock)
         {
            this.shownClock = clock;
            this.clockLabel.text = clock;
         }

         var who:String = PixelText.fit((Replay.watchingName.length > 0 ? Replay.watchingName.toUpperCase() : "A RUN") + "  --  REPLAY",W - 24,1);
         if(who != this.shownName)
         {
            this.shownName = who;
            this.nameLabel.text = who;
         }

         var mask:int = Replay.mask();
         if(mask != this.shownMask)
         {
            this.shownMask = mask;
            var bits:Array = [4,1,2];
            var i:int = 0;
            while(i < this.keys.length)
            {
               var on:Boolean = (mask & int(bits[i])) != 0;
               if(on != Boolean(this.keys[i].on))
               {
                  this.redrawKey(this.keys[i],on);
               }
               i++;
            }
         }
      }
   }
}
