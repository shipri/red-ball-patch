package
{
   import Box2D.Common.Math.b2Vec2;
   import Box2D.Dynamics.b2Body;
   import Levels.Level;
   import flash.display.DisplayObject;
   import flash.display.MovieClip;
   import flash.events.Event;
   import flash.events.KeyboardEvent;
   import flash.media.SoundChannel;
   import flash.utils.getTimer;

   /**
    * A level built in the editor: the same art and the same physics as the
    * game's own, assembled from the layout EditorState holds.
    *
    * Each block takes a clip from ArtFactory -- a real piece of a real level --
    * is put where the editor put it, and is handed to Level.CreateBodyAt with
    * the shape and physics its own level gives it, so a platform is as solid
    * and a spring as bouncy as in the level it came from.
    *
    * What the art cannot carry is what a level's *code* did with it: level 7's
    * platforms move because `Level_7.as` moves them, level 11's spikes kill
    * because its Update says so.  Here that is done from PartSettings: a part
    * that kills is checked against the ball's contacts, a part that moves is
    * walked along its track every frame with a velocity that carries whatever
    * is standing on it, and a part that is not anchored is left to gravity.
    *
    * A playtest is also a recording, and the clock it is timed by starts with
    * the first key the player presses -- the same moment the game's own clock
    * starts, so what is filed is what is shown.
    *
    * Watching a run puts the level together from the code the run carries and
    * then hands the world back to the recording every frame: the ball's place
    * and lean, the keys that were held, every part where it was.  Parts are
    * looked up by the layout slot they came from, so a part the rebuild cannot
    * make cannot put the others out of step, and anything that moved is put
    * back in tenths of a pixel, gliding between samples.
    */
   public class CustomLevel extends Level
   {
      private static const STEP:Number = 0.03333333333333333;

      /** The keys a run records, as bits of one number in a sample. */
      public static const KEY_LEFT:int = 1;
      public static const KEY_RIGHT:int = 2;
      public static const KEY_UP:int = 4;
      public static const KEY_JUMP:int = 8;

      private var killers:Array = [];
      private var movers:Array = [];
      private var parts:Array = [];
      private var bySlot:Object = {};
      private var slots:Array = [];
      private var ghosts:Array = [];
      private var started:Number = 0;
      private var finished:Boolean = false;
      private var lastTick:int = 0;
      private var watching:Boolean = false;
      /** Whether this run is being recorded: a page playtest is not. */
      private var recording:Boolean = true;

      /** The map this level was built from, as a code: what a run carries. */
      private var builtCode:String = "";
      private var racing:Boolean = false;

      /** Whether the run has begun: the clock starts with the first key. */
      private var startedRun:Boolean = false;
      private var clock:ClockDisp;

      /** Keys held right now, and whether this frame set a jump off. */
      private var left:Boolean = false;
      private var right:Boolean = false;
      private var up:Boolean = false;
      private var jumped:Boolean = false;

      /** The jump sound, played back from a recording. */
      private var jumpSound:BallJumpSound = new BallJumpSound();
      private var jumpChannel:SoundChannel;
      private var lastMask:int = 0;

      public function CustomLevel()
      {
         super();
         this.started = getTimer();
         this.watching = Replay.isWatching();
         this.racing = Replay.isGhosting() && !this.watching;
         if(this.racing)
         {
            // a run starting over puts the run it races back at its start too
            Replay.resetRace();
         }

         // a run carries the level it was made on: build that one, without
         // taking it away from whoever is watching or racing on it
         var keep:Object = null;
         if(this.watching || this.racing)
         {
            var borrowed:String = Replay.levelCode();
            if(borrowed.length > 0 && borrowed.toLowerCase() != EditorState.toCode().toLowerCase())
            {
               var was:Object = EditorState.snapshot();
               if(EditorState.fromCode(borrowed) == null)
               {
                  keep = was;
               }
               else
               {
                  EditorState.restore(was);
               }
            }
         }

         Diag.note("custom level: " + EditorState.layout.length + " parts, ball at " +
            EditorState.startX + "," + EditorState.startY);
         this.Build(EditorState.layout);
         // what was actually built is what a recording of it should say
         var builtCode:String = EditorState.toCode();
         this.builtCode = builtCode;
         if(keep != null)
         {
            EditorState.restore(keep);
         }

         this.lastTick = getTimer();
         this.clock = ClockDisp.getInstance();
         // a fresh run reads 00:00.000 until the first key is pressed, and a
         // replay is not a run at all: its time is on the bar
         this.clock.reset();
         ++Diag.built;
         PlayedLevels.note(EditorState.toCode(),Published.playingName,Published.playingId);
         this.addEventListener(Event.REMOVED_FROM_STAGE,this.dispose);

         if(this.watching)
         {
            // a watched run is the world now, so its keys are taken here: space
            // to pause, the arrows to step a sample at a time
            Preloader.stageLink.addEventListener(KeyboardEvent.KEY_DOWN,this.replayKey);
            this.lastMask = Replay.mask();
         }
         else if(WebBridge.webRun)
         {
            // A page playtest is not a run for the board: there is nobody to
            // send it to and no ghost to race.  Recording it anyway meant a
            // sample of every part of the level, every frame, for as long as
            // the run lasted -- the array only ever grew, and the world was
            // asked for every part's position to fill it.
            this.recording = false;
         }
         else
         {
            Replay.startRecording(this.slots,builtCode);
            Preloader.stageLink.addEventListener(KeyboardEvent.KEY_DOWN,this.recordKeyDown);
            Preloader.stageLink.addEventListener(KeyboardEvent.KEY_UP,this.recordKeyUp);
         }
         this.makeGhosts();
      }

      /** The runs shown beside this one: their balls, in their own colours. */
      private function makeGhosts() : void
      {
         if(!this.recording && !this.watching)
         {
            return;
         }
         var first:int = this.watching ? 1 : 0;
         var i:int = first;
         while(i < Replay.ghostCount())
         {
            var spot:Array = Replay.ghostAt(i);
            var e:Object = Replay.ghosts[i];
            var view:Ghost = new Ghost(String(e.name),uint(e.colour));
            view.name = "ghost" + String(i);
            if(spot != null)
            {
               view.moveTo(Number(spot[0]),Number(spot[1]));
            }
            addChildAt(view,0);
            this.ghosts.push({"view":view,"index":i});
            i++;
         }
      }

      /** Everything this level put on the stage by hand, and what it listens to. */
      private function dispose(param1:Event) : void
      {
         Preloader.stageLink.removeEventListener(KeyboardEvent.KEY_DOWN,this.replayKey);
         Preloader.stageLink.removeEventListener(KeyboardEvent.KEY_DOWN,this.recordKeyDown);
         Preloader.stageLink.removeEventListener(KeyboardEvent.KEY_UP,this.recordKeyUp);
         this.jumpChannel = null;
      }

      /**
       * Crossing the line.  The celebration plays; underneath it the run is
       * measured against this machine's best for the level first -- a slower
       * run says so and is not sent anywhere -- and only a personal best is
       * filed, with the line at the bottom saying how that went.
       */
      override public function PlayerWin() : void
      {
         super.PlayerWin();
         if(this.finished || Replay.isWatching())
         {
            return;
         }
         this.finished = true;
         var self:CustomLevel = this;
         var host:Game = this.parent as Game;
         var ms:int = Replay.runMs;
         // The run belongs to the map it was made on -- `this.builtCode` is
         // that map, exactly as it was built -- and, when that map has been
         // published, to its ID.  A map that was never published has no board
         // anywhere but this machine, so nothing about it is sent.
         var id:String = Published.playingId == null ? "" : Published.playingId;
         var code:String = this.builtCode.length > 0 ? this.builtCode : EditorState.toCode();
         var boardKey:String = id.length > 0 ? id : code;
         // the ID, the local number and the map are all names this level's
         // best time can be under; the run has to beat the best of them
         var local:String = Published.localRecordKey();
         var keys:Array = [boardKey,code];
         if(local.length > 0)
         {
            keys.push(local);
         }
         var was:int = Records.bestOf(keys);
         Replay.stopGhosts();

         // A run is a run however short it is: the only thing that cannot be
         // filed is a clock that never started, which reads 00:00.000 and
         // would sit on the board as a time nobody could ever run.
         if(ms < 1)
         {
            this.say(host,"RUN COMPLETED -- THE CLOCK DID NOT RUN, SO THERE IS NOTHING TO FILE",0xFFC24A);
            return;
         }

         // a run that lands exactly on the best time is a tie, not a loss: it
         // is filed like any other, and the board says so too
         var tie:Boolean = was > 0 && ms == was;
         if(was > 0 && ms > was)
         {
            var slower:Number = (ms - was) / 1000;
            this.say(host,"RUN COMPLETED -- " + slower.toFixed(2) + "S SLOWER THAN YOUR PB " + Replay.clock(was),0xFFC24A);
            return;
         }

         // a personal best: kept here whether or not the board can be reached,
         // under the board's name for the level and under the kept one, so
         // editing the map later does not lose it
         Records.offer(boardKey,ms);
         Records.offer(code,ms);
         if(local.length > 0)
         {
            Records.offer(local,ms);
         }
         var better:String = tie ? " -- A TIE WITH YOUR PB!" : (was > 0 ? " " + ((was - ms) / 1000).toFixed(2) + "S BETTER THAN YOUR PB" : "");

         if(id.length == 0)
         {
            this.say(host,"RUN COMPLETED -- NEW PB " + Replay.clock(ms) + better + " -- THIS MAP IS NOT PUBLISHED, SO THE TIME STAYS HERE",0x9BE86A);
            return;
         }

         if(!Profile.hasName())
         {
            this.say(host,"RUN COMPLETED -- NEW PB " + Replay.clock(ms) + better + " -- SET A NAME ON THE MENU TO FILE IT",0x9BE86A);
            return;
         }

         var path:String = Replay.encoded();
         if(path.length < 6)
         {
            this.say(host,"RUN COMPLETED -- NEW PB " + Replay.clock(ms) + better + " -- NO REPLAY WAS KEPT, SO IT STAYS HERE",0x9BE86A);
            return;
         }

         this.say(host,"RUN COMPLETED -- NEW PB " + Replay.clock(ms) + better + " -- SENDING TO THE LEADERBOARD...",0x7FD4FF);
         Board.submit(id,code,Profile.getName(),ms,0,path,Replay.stepMs,function(param1:Boolean, param2:Object):void
         {
            if(param1 && param2 != null)
            {
               var filed:String = String(param2.name == null ? Profile.getName() : param2.name);
               Profile.setFiledName(filed);
               // somebody else already has this exact time: that is a tie
               if(Boolean(param2.tie) || tie)
               {
                  self.say(host,"TIE!!!! " + Replay.clock(ms) + " -- FILED AS " + filed + "  #" + int(param2.rank),0xFFC24A);
                  return;
               }
               self.say(host,"FILED AS " + filed + "  #" + int(param2.rank) + "  " + Replay.clock(ms),0x9BE86A);
               return;
            }
            var why:String = param2 == null || param2.error == null ? "no answer" : String(param2.error);
            self.say(host,"NEW PB " + Replay.clock(ms) + " -- COULD NOT FILE IT: " + why,0xFF7B72);
         });
      }

      /**
       * A watched run's keys: space plays and pauses it, the arrows step one
       * sample at a time.  The game's own keys keep working around them.
       */
      private function replayKey(param1:KeyboardEvent) : void
      {
         if(param1.keyCode == 32)
         {
            if(Replay.playing)
            {
               Replay.pause();
            }
            else
            {
               Replay.unpause();
            }
            return;
         }
         if(param1.keyCode == 37)
         {
            Replay.stepBy(-1);
            return;
         }
         if(param1.keyCode == 39)
         {
            Replay.stepBy(1);
            return;
         }
         if(param1.keyCode == 36)
         {
            Replay.seek(0);
            return;
         }
      }

      /** The keys a playtest records: the game's own three, and the jump. */
      private function recordKeyDown(param1:KeyboardEvent) : void
      {
         switch(param1.keyCode)
         {
            case 37:
            case 65:
               this.left = true;
               this.begin();
               break;
            case 39:
            case 68:
               this.right = true;
               this.begin();
               break;
            case 38:
            case 87:
               this.up = true;
               this.begin();
               break;
         }
      }

      /**
       * The run starts with the first key pressed -- the moment the game's own
       * clock starts -- so the time filed is the time shown.
       */
      private function begin() : void
      {
         if(this.startedRun)
         {
            return;
         }
         this.startedRun = true;
         this.lastTick = getTimer();
         this.clock.frames = 0;
         this.clock.setMs(0);
         this.clock.unpause();
      }

      private function recordKeyUp(param1:KeyboardEvent) : void
      {
         switch(param1.keyCode)
         {
            case 37:
            case 65:
               this.left = false;
               break;
            case 39:
            case 68:
               this.right = false;
               break;
            case 38:
            case 87:
               this.up = false;
               break;
         }
      }

      /** The keys held right now, as the bits a sample records. */
      private function keyMask() : int
      {
         var m:int = 0;
         if(this.left)
         {
            m = m | KEY_LEFT;
         }
         if(this.right)
         {
            m = m | KEY_RIGHT;
         }
         if(this.up)
         {
            m = m | KEY_UP;
         }
         if(this.jumped)
         {
            m = m | KEY_JUMP;
         }
         return m;
      }

      /** The line at the bottom of the game, when there is a game to say it on. */
      private function say(param1:Game, param2:String, param3:uint) : void
      {
         if(param1 == null || param1.parent == null)
         {
            return;
         }
         param1.notice(param2,param3);
      }

      private function Build(param1:Array) : void
      {
         var goal:MovieClip = null;
         var block:Object = null;
         var clip:MovieClip = null;
         var i:int = 0;
         while(i < param1.length)
         {
            var slot:int = i;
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
               this.MakePart(item,block,clip,slot);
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

      /**
       * A block's shape, in the size it is actually drawn at.
       *
       * The catalogue records each block's outlines in the pixels its own art
       * was drawn in; a clip that a level scaled would be drawn smaller than
       * that, and its body would then be bigger than the thing you can see.
       */
      private function ShapeOf(param1:Object, param2:MovieClip) : Array
      {
         var v:Array = param1.v as Array;
         if(v == null || v.length == 0 || !(v[0] is Array))
         {
            return v;
         }
         var sx:Number = param2.scaleX;
         var sy:Number = param2.scaleY;
         if(sx == 1 && sy == 1)
         {
            return v;
         }
         var out:Array = [];
         var i:int = 0;
         while(i < v.length)
         {
            var poly:Array = v[i];
            var copy:Array = [];
            var j:int = 0;
            while(j < poly.length)
            {
               copy.push([Number(poly[j][0]) * sx,Number(poly[j][1]) * sy]);
               j++;
            }
            out.push(copy);
            i++;
         }
         return out;
      }

      /** One block: its body, and whatever its settings say it does. */
      private function MakePart(param1:Object, param2:Object, param3:MovieClip, param4:int) : void
      {
         var s:Object = PartSettings.of(param1,param2);
         var density:Number = Number(param2.d);
         if(int(s.a) != 0)
         {
            // ANCHOR wins over everything, including the part's own weight: a
            // bolted down block is a static body, full stop.
            density = 0;
         }
         else if(density <= 0)
         {
            density = 1;
         }
         else if(int(s.m) != 0)
         {
            density = Math.max(density,3);
         }
         var body:b2Body = this.CreateBodyAt(param3,String(param2.t),density,Number(param2.f),Number(param2.r),this.ShapeOf(param2,param3));
         if(body == null)
         {
            return;
         }
         // every part is recorded under the layout slot it came from, so a
         // rebuild that cannot make one of them cannot shift the others
         this.slots.push(param4);
         this.parts.push({"slot":param4,"body":body,"clip":param3});
         this.bySlot[param4] = this.parts.length - 1;
         if(int(s.k) != 0)
         {
            this.killers.push(body);
         }
         if(int(s.m) != 0)
         {
            // A part on a track must not tumble: it stays square to its track.
            body.m_flags |= b2Body.e_fixedRotationFlag;
            body.SetMassFromShapes();
            body.AllowSleeping(false);
            var size:Number = int(s.m) == PartSettings.MOVE_X ? param3.width : param3.height;
            if(size < 20 || size > 400)
            {
               size = 80;
            }
            // The editor can set the track by hand; otherwise it is a multiple
            // of the part's own size, so a long platform travels further.
            var reach:Number = int(s.r) > 0 ? Number(s.r) / Level.m_physScale : size * PartSettings.reachOf(int(s.v)) / Level.m_physScale;
            this.movers.push({
               "body":body,
               "clip":param3,
               "axis":int(s.m),
               "speed":PartSettings.speedOf(int(s.v)) / Level.m_physScale,
               "reach":reach,
               "baseX":body.GetXForm().position.x,
               "baseY":body.GetXForm().position.y,
               "dir":1
            });
         }
      }

      /** An angle as a sample carries it: tenths of a degree, under a turn. */
      private function Degrees(param1:Number) : Number
      {
         var d:Number = Math.round(param1 * 1800 / Math.PI) % 3600;
         if(d < 0)
         {
            d += 3600;
         }
         return d;
      }

      private function DegreesOf(param1:b2Body) : Number
      {
         return param1 == null ? 0 : this.Degrees(param1.GetAngle());
      }

      /** A replay's world: the ball, the keys, and every part where it was. */
      private function Pose() : void
      {
         if(this.playerBox == null || this.playerBox.body == null)
         {
            return;
         }
         var point:Array = Replay.place();
         if(point == null)
         {
            return;
         }
         var x:Number = Number(point[0]);
         var y:Number = Number(point[1]);
         var deg:Number = point.length > 2 ? Number(point[2]) : 0;
         var body:b2Body = this.playerBox.body;
         body.SetXForm(new b2Vec2(x / Level.m_physScale,y / Level.m_physScale),deg * Math.PI / 180);
         body.SetLinearVelocity(new b2Vec2(0,0));
         body.SetAngularVelocity(0);
         this.playerBox.x = x;
         this.playerBox.y = y;
         this.playerBox.rotation = deg;

         var recorded:Array = Replay.partSlots();
         var i:int = 0;
         while(i < recorded.length)
         {
            var at:int = 4 + i * 3;
            if(at + 2 < point.length)
            {
               var index:int = int(this.bySlot[int(recorded[i])]);
               if(this.bySlot[int(recorded[i])] != null)
               {
                  this.PosePart(this.parts[index],Number(point[at]),Number(point[at + 1]),Number(point[at + 2]));
               }
            }
            i++;
         }
      }

      /** A replay's part: the body and its art, where the run had them. */
      private function PosePart(param1:Object, param2:Number, param3:Number, param4:Number) : void
      {
         var body:b2Body = param1.body as b2Body;
         if(body == null)
         {
            return;
         }
         body.SetXForm(new b2Vec2(param2 / Level.m_physScale,param3 / Level.m_physScale),param4 * Math.PI / 180);
         body.SetLinearVelocity(new b2Vec2(0,0));
         body.SetAngularVelocity(0);
         var clip:MovieClip = param1.clip as MovieClip;
         if(clip != null)
         {
            clip.x = param2;
            clip.y = param3;
            clip.rotation = param4;
         }
      }

      /** Where the runs shown beside this one have got to. */
      private function driveGhosts() : void
      {
         var i:int = 0;
         while(i < this.ghosts.length)
         {
            var spot:Array = Replay.ghostAt(int(this.ghosts[i].index));
            if(spot != null)
            {
               (this.ghosts[i].view as Ghost).moveTo(Number(spot[0]),Number(spot[1]));
            }
            i++;
         }
      }

      /**
       * The world's own keys, taken from the recording: something to see, and
       * the jump sound the run made.
       */
      private function WatchKeys() : void
      {
         var mask:int = Replay.mask();
         if((mask & KEY_JUMP) != 0 && (this.lastMask & KEY_JUMP) == 0)
         {
            this.PlayJump();
         }
         this.lastMask = mask;
      }

      private function PlayJump() : void
      {
         if(!Game.soundIs || this.jumpChannel != null)
         {
            return;
         }
         try
         {
            this.jumpChannel = this.jumpSound.play(0,1);
            if(this.jumpChannel != null)
            {
               this.jumpChannel.addEventListener(Event.SOUND_COMPLETE,this.jumpComplete);
            }
         }
         catch(e:Error)
         {
            this.jumpChannel = null;
         }
      }

      private function jumpComplete(param1:Event) : void
      {
         this.jumpChannel = null;
      }

      /**
       * Walk every moving part along its track before the world steps.
       *
       * A part is pushed rather than teleported, so whatever is standing on it
       * is carried along by friction, the way level 7's platforms carry the
       * ball; when it reaches the end of its track it turns round.  The track
       * is measured from where the part was put, and is as long as the part is
       * wide (or tall, for one that goes up and down).
       */
      private function Drive(param1:Number) : void
      {
         var i:int = 0;
         while(i < this.movers.length)
         {
            var m:Object = this.movers[i];
            i++;
            var body:b2Body = m.body as b2Body;
            var sideways:Boolean = m.axis == PartSettings.MOVE_X;
            var speed:Number = Number(m.speed);
            var base:Number = sideways ? Number(m.baseX) : Number(m.baseY);
            var reach:Number = Number(m.reach);
            var at:Number = sideways ? body.GetXForm().position.x : body.GetXForm().position.y;
            var dir:Number = Number(m.dir);
            if(at >= base + reach)
            {
               dir = -1;
               m.dir = dir;
            }
            else if(at <= base - reach)
            {
               dir = 1;
               m.dir = dir;
            }
            if(body.IsStatic())
            {
               // A bolted down part still travels, but it is moved by hand and
               // its art moved with it, because the level only follows dynamic
               // bodies.
               var next:Number = at + dir * speed * param1;
               if(next > base + reach)
               {
                  next = base + reach;
                  m.dir = -1;
               }
               else if(next < base - reach)
               {
                  next = base - reach;
                  m.dir = 1;
               }
               var nx:Number = sideways ? next : body.GetXForm().position.x;
               var ny:Number = sideways ? body.GetXForm().position.y : next;
               body.SetXForm(new b2Vec2(nx,ny),body.GetAngle());
               m.clip.x = nx * Level.m_physScale;
               m.clip.y = ny * Level.m_physScale;
               continue;
            }
            body.WakeUp();
            body.SetLinearVelocity(new b2Vec2(sideways ? dir * speed : 0,sideways ? 0 : dir * speed));
         }
      }

      /** Whether the ball is on something, the way the game's own jump test asks. */
      private function Standing() : Boolean
      {
         if(this.playerBox == null || this.playerBox.body == null)
         {
            return false;
         }
         var p:b2Vec2 = this.playerBox.body.GetPosition();
         return this.GetBodyAtPoint(p.x,p.y + 0.4,true) != null || this.GetBodyAtPoint(p.x - 0.2,p.y + 0.38,true) != null || this.GetBodyAtPoint(p.x + 0.2,p.y + 0.38,true) != null;
      }

      override public function Update(param1:Event) : void
      {
         var now:int = getTimer();
         var delta:int = now - this.lastTick;
         this.lastTick = now;
         if(delta < 0)
         {
            delta = 0;
         }
         if(delta > 200)
         {
            delta = 200;
         }

         if(this.watching)
         {
            // a replay moves the world itself, so nothing is walked along a
            // track underneath it, and it moves at its recorded pace
            Replay.advance(delta);
         }
         else
         {
            this.Drive(STEP);
            if(this.startedRun && !this.finished)
            {
               Replay.advanceRace(delta);
            }
         }

         super.Update(param1);

         if(this.watching)
         {
            // after the world has stepped, so what is drawn is what was run
            this.Pose();
            this.WatchKeys();
            this.driveGhosts();
            return;
         }

         if(!this.playerBox.IsLive())
         {
            return;
         }

         this.driveGhosts();

         if(this.up && this.Standing())
         {
            this.jumped = true;
         }

         if(this.startedRun && !this.recording)
         {
            // no samples: the clock is the only thing the run has to say
            Replay.runMs += Replay.FRAME_MS;
            this.clock.setMs(Replay.runMs);
            this.jumped = false;
         }
         else if(this.startedRun && this.recording)
         {
            // the clock the player reads is the clock the board is given
            this.clock.setMs(Replay.runMs);
            var sample:Array = [
               Math.round(this.playerBox.x * 10),
               Math.round(this.playerBox.y * 10),
               this.DegreesOf(this.playerBox.body),
               this.keyMask()
            ];
            var i:int = 0;
            while(i < this.parts.length)
            {
               var part:Object = this.parts[i];
               sample.push(Math.round(Number(part.clip.x) * 10));
               sample.push(Math.round(Number(part.clip.y) * 10));
               sample.push(this.DegreesOf(part.body as b2Body));
               i++;
            }
            // one step of the world is one step of the run, whatever the
            // machine managed in wall time: the level is what is timed
            if(Replay.tick(sample,Replay.FRAME_MS))
            {
               // the jump bit belongs to the sample that took it
               this.jumped = false;
            }
         }

         if(this.playerBox.y > 900)
         {
            PlayerDie();
            return;
         }
         var k:int = 0;
         while(k < this.killers.length)
         {
            if(this.myContactListener.playerContactBodies.indexOf(this.killers[k]) != -1)
            {
               PlayerDie();
               return;
            }
            k++;
         }
      }
   }
}
