package Levels
{
   import Box2D.Collision.Shapes.b2CircleDef;
   import Box2D.Collision.Shapes.b2PolygonDef;
   import Box2D.Collision.Shapes.b2Shape;
   import Box2D.Collision.b2AABB;
   import Box2D.Common.Math.b2Vec2;
   import Box2D.Dynamics.Joints.b2Joint;
   import Box2D.Dynamics.b2Body;
   import Box2D.Dynamics.b2BodyDef;
   import Box2D.Dynamics.b2World;
   import caurina.transitions.Tweener;
   import flash.display.MovieClip;
   import flash.display.Shape;
   import flash.display.Sprite;
   import flash.events.Event;
   import flash.events.KeyboardEvent;
   import flash.events.TimerEvent;
   import flash.geom.Point;
   import flash.geom.Rectangle;
   import flash.media.SoundChannel;
   import flash.media.SoundTransform;
   import flash.ui.Keyboard;
   import flash.utils.Timer;
   import flash.utils.getTimer;
   
   public class Level extends MovieClip
   {
      
      public static const m_physScale:Number = 30;
      
      public static const defaultDensity:Number = 1;
      
      /** Solver iterations a step; Settings.physics() decides how many. */
      public static var m_iterations:int = 10;
      
      /** Whether SETTINGS -> ENGINE has been read into the line above. */
      private static var iterationsReady:Boolean = false;
      
      /** Read the engine setting into `m_iterations`, now. */
      public static function refreshIterations() : void
      {
         iterationsReady = true;
         try
         {
            m_iterations = Settings.iterations();
         }
         catch(e:Error)
         {
            m_iterations = 10;
         }
      }
      
      public static const defaultRestitution:Number = 0.2;
      
      public static const m_timeStep:Number = 0.03333333333333333;
      
      public static var lastCheckNum:int = 0;
      
      public static const defaultFriction:Number = 1;
      
      public static var beginFlag:Boolean = false;
      
      public static var fullRunFlag:Boolean = false;
      
      public static const deathDelayFrames:int = 39;
      
      private var isEnd:Boolean;
      
      private var isDying:Boolean = false;
      
      private var ballDieSound:BallDieSound = new BallDieSound();
      
      protected var checkPoints:Array = new Array();
      
      private var ballDieSoundChannel:SoundChannel;
      
      private var levelSoundChannel:SoundChannel;
      
      protected var m_ground:b2Body;
      
      protected var id:int;
      
      protected var transformCheckBoxSound:SoundTransform = new SoundTransform(4,0);
      
      protected var m_aim:MovieClip;
      
      private var scaleTimer:Timer;
      
      private var Left:Boolean;
      
      protected var myContactListener:MyContactListener;
      
      protected var playerBox:PlayerBox;
      
      protected var checkBoxSound:CheckBoxSound = new CheckBoxSound();
      
      protected var checkBoxSoundChannel:SoundChannel;
      
      private var m_joint:Sprite;
      
      private var Up:Boolean;
      
      private var jumpTimer:Timer = new Timer(20,1);
      
      protected var m_world:b2World;
      
      private var Down:Boolean;
      
      protected var playerStartPosition:Point = new Point(0,0);
      
      private var ballJumpSound:BallJumpSound = new BallJumpSound();
      
      protected var isWin:Boolean;
      
      private var backGround:BackGround;
      
      protected var m_sprite:Sprite;
      
      protected var jumpPlatformSoundChannel:SoundChannel;
      
      protected var jumpPlatformSound:JumpPlatformSound = new JumpPlatformSound();
      
      protected var isLose:Boolean;
      
      private var ballJumpSoundChannel:SoundChannel;
      
      private var levelSound:LevelSound = new LevelSound();
      
      private var transformLevelSound:SoundTransform = new SoundTransform(4,0);
      
      private var transformDieSound:SoundTransform = new SoundTransform(0.4,0);
      
      private var Right:Boolean;
      
      private var backGroundStartPosition:Point = new Point(0,0);
      
      public var aVariable:Boolean = false;
      
      public var wVariable:Boolean = false;
      
      public var dVariable:Boolean = false;
      
      public function Level()
      {
         super();
         this.m_sprite = this;
         var _loc1_:b2AABB = new b2AABB();
         _loc1_.lowerBound.Set(-1000,-1000);
         _loc1_.upperBound.Set(1000,1000);
         var _loc2_:b2Vec2 = new b2Vec2(0,10);
         this.m_world = new b2World(_loc1_,_loc2_,true);
         this.m_ground = this.m_world.GetGroundBody();
         this.myContactListener = new MyContactListener();
         this.m_world.SetContactListener(this.myContactListener);
         this.backGround = this.m_sprite.getChildByName("backGroundMC") as BackGround;
         if(this.backGround != null)
         {
            this.backGroundStartPosition = new Point(this.backGround.x,this.backGround.y);
         }
         this.m_aim = this.m_sprite.getChildByName("levelAim") as MovieClip;
         if(this.m_aim != null)
         {
            this.m_aim.stop();
         }
         this.m_joint = new Sprite();
         this.m_sprite.addChildAt(this.m_joint,this.m_sprite.numChildren);
         this.scaleTimer = new Timer(1000,0);
         this.scaleTimer.addEventListener(TimerEvent.TIMER,this.scaleTimerHandler);
         this.SetControl();
         this.isEnd = false;
         var _loc4_:int = 0;
         while(_loc4_ < 5)
         {
            if(!this.getChildByName("checkPoint" + _loc4_.toString()))
            {
               break;
            }
            this.checkPoints.push(this.getChildByName("checkPoint" + _loc4_.toString()));
            this.checkPoints[_loc4_].stop();
            if(lastCheckNum > _loc4_)
            {
               this.checkPoints[_loc4_].gotoAndStop(5);
            }
            _loc4_++;
         }
         if(this.checkPoints.length > lastCheckNum && this.checkPoints[lastCheckNum] != null)
         {
            this.playerStartPosition = new Point(this.checkPoints[lastCheckNum].x,this.checkPoints[lastCheckNum].y);
         }
         this.playerBox = new PlayerBox(this.playerStartPosition.x,this.playerStartPosition.y,this.m_world,this.m_sprite);
         addEventListener(Event.REMOVED_FROM_STAGE,this.cullHandler);
      }
      
      public function cullHandler(e:Event) : void
      {
         Preloader.stageLink.removeEventListener(KeyboardEvent.KEY_UP,this.KeyUpHandler);
         Preloader.stageLink.removeEventListener(KeyboardEvent.KEY_DOWN,this.KeyDownHandler);
         ClockDisp.getInstance().removeEventListener("Counter",this.playerWinHandler);
         ClockDisp.getInstance().removeEventListener("DeathCounter",this.playerDieHandler);
         // A level that has left the stage is finished, and everything it made
         // has to go with it: the timer it ticks, its world, and every body in
         // it.  Doing that on the way out is what keeps a tenth run from
         // carrying the first nine around -- same physics, nothing left over.
         if(this.scaleTimer != null)
         {
            try
            {
               this.scaleTimer.stop();
               this.scaleTimer.removeEventListener(TimerEvent.TIMER,this.scaleTimerHandler);
            }
            catch(eTimer:Error)
            {
            }
            this.scaleTimer = null;
         }
         this.releaseWorld();
      }

      /** Take the world apart: every body, then the world itself. */
      private function releaseWorld() : void
      {
         try
         {
            if(this.m_world != null)
            {
               var guard:int = 0;
               while(this.m_world.m_bodyList != null && guard < 4096)
               {
                  this.m_world.DestroyBody(this.m_world.m_bodyList);
                  guard++;
               }
               this.m_world.SetContactListener(null);
            }
         }
         catch(eWorld:Error)
         {
         }
         this.playerBox = null;
         this.myContactListener = null;
         this.m_world = null;
      }
      
      private function KeyDownHandler(param1:KeyboardEvent) : void
      {
         switch(param1.keyCode)
         {
            case Keyboard.LEFT:
            case 65:
               if(!this.Left)
               {
                  this.aVariable = true;
               }
               this.Left = true;
               if(beginFlag)
               {
                  ClockDisp.getInstance().unpause();
                  (this.parent as Game).timerH = getTimer();
                  beginFlag = false;
               }
               break;
            case Keyboard.RIGHT:
            case 68:
               if(!this.Right)
               {
                  this.dVariable = true;
               }
               this.Right = true;
               if(beginFlag)
               {
                  ClockDisp.getInstance().unpause();
                  (this.parent as Game).timerH = getTimer();
                  beginFlag = false;
               }
               break;
            case Keyboard.UP:
            case 87:
               if(!this.Up)
               {
                  this.wVariable = true;
               }
               this.Up = true;
               if(beginFlag)
               {
                  ClockDisp.getInstance().unpause();
                  (this.parent as Game).timerH = getTimer();
                  beginFlag = false;
               }
         }
      }
      
      public function GetBodyAtPoint(param1:Number, param2:Number, param3:Boolean = false) : b2Body
      {
         var _loc10_:b2Shape = null;
         var _loc12_:Boolean = false;
         var _loc4_:b2Vec2 = new b2Vec2(param1,param2);
         var _loc5_:b2AABB = new b2AABB();
         _loc5_.lowerBound.Set(param1 - 0.001,param2 - 0.001);
         _loc5_.upperBound.Set(param1 + 0.001,param2 + 0.001);
         var _loc6_:Array = new Array();
         var _loc7_:int = this.m_world.Query(_loc5_,_loc6_,10);
         var _loc8_:b2Body = null;
         var _loc9_:int = 0;
         while(_loc9_ < _loc7_)
         {
            if(_loc6_[_loc9_].GetBody().IsStatic() == false || param3)
            {
               _loc10_ = _loc6_[_loc9_] as b2Shape;
               _loc12_ = _loc10_.TestPoint(_loc10_.GetBody().GetXForm(),_loc4_);
               if(_loc12_)
               {
                  _loc8_ = _loc10_.GetBody();
                  break;
               }
            }
            _loc9_++;
         }
         return _loc8_;
      }
      
      public function DrawJoint(param1:b2Joint) : void
      {
         var _loc2_:b2Body = param1.m_body1;
         var _loc3_:b2Body = param1.m_body2;
         var _loc4_:b2Vec2 = _loc2_.GetPosition();
         var _loc5_:b2Vec2 = _loc3_.GetPosition();
         var _loc6_:b2Vec2 = param1.GetAnchor1();
         var _loc7_:b2Vec2 = param1.GetAnchor2();
         switch(param1.m_type)
         {
            case b2Joint.e_distanceJoint:
               this.m_joint.graphics.moveTo(_loc6_.x * m_physScale,_loc6_.y * m_physScale);
               this.m_joint.graphics.lineTo(_loc7_.x * m_physScale,_loc7_.y * m_physScale);
         }
      }
      
      private function playerWinHandler(param1:Event) : void
      {
         this.isWin = true;
      }
      
      private function ballDieCompleteHandler(param1:Event) : void
      {
         this.ballDieSoundChannel = null;
      }
      
      private function KeyUpHandler(param1:KeyboardEvent) : void
      {
         switch(param1.keyCode)
         {
            case Keyboard.LEFT:
            case 65:
               this.Left = false;
               break;
            case Keyboard.RIGHT:
            case 68:
               this.Right = false;
               break;
            case Keyboard.UP:
            case 87:
               this.Up = false;
         }
      }
      
      private function scaleTimerHandler(param1:TimerEvent) : void
      {
         var _loc2_:* = 0.001 * Math.pow(this.playerBox.body.GetLinearVelocity().Length(),2);
         Tweener.addTween(this.m_sprite,{
            "scaleX":1 - _loc2_,
            "scaleY":1 - _loc2_,
            "time":1,
            "transition":"easeInQuint"
         });
      }
      
      public function DestroyBody(param1:b2Body) : void
      {
         if(param1 != null)
         {
            param1.m_userData.parent.removeChild(param1.m_userData);
            this.m_world.DestroyBody(param1);
         }
      }
      
      public function Lose() : Boolean
      {
         return this.isLose;
      }
      
      public function Win() : Boolean
      {
         return this.isWin;
      }
      
      public function PlayerDie() : void
      {
         var _loc2_:PlayerDiePart = null;
         var _loc4_:b2Body = null;
         if(!this.isDying)
         {
            this.isDying = true;
            ClockDisp.getInstance().addEventListener("DeathCounter",this.playerDieHandler);
            ClockDisp.getInstance().DeathDelay(deathDelayFrames);
         }
         this.OutControl();
         var _loc1_:int = 0;
         while(_loc1_ < 8)
         {
            _loc2_ = new PlayerDiePart();
            _loc2_.x = this.playerBox.x - 4 + 5 * Math.random() - 5 * Math.random();
            _loc2_.y = this.playerBox.y - 4 + 5 * Math.random() - 5 * Math.random();
            _loc2_.name = "playerDiePart" + _loc1_.toString();
            this.m_sprite.addChild(_loc2_);
            _loc4_ = this.CreateBody("playerDiePart" + _loc1_.toString(),"Circle",defaultDensity,defaultFriction,0,[8]);
            _loc4_.SetLinearVelocity(new b2Vec2(this.playerBox.body.GetLinearVelocity().x / 3 + 7 * Math.cos(_loc1_ * 2 * Math.PI / 8),this.playerBox.body.GetLinearVelocity().y / 3 + 7 * Math.sin(_loc1_ * 2 * Math.PI / 8)));
            _loc1_++;
         }
         this.playerBox.Kill();
         if(Game.soundIs && !this.ballDieSoundChannel)
         {
            this.ballDieSoundChannel = this.ballDieSound.play(0,1);
            this.ballDieSoundChannel.soundTransform = this.transformDieSound;
            this.ballDieSoundChannel.addEventListener(Event.SOUND_COMPLETE,this.ballDieCompleteHandler);
         }
      }
      
      private function ballJumpCompleteHandler(param1:Event) : void
      {
         this.ballJumpSoundChannel = null;
      }
      
      public function PlayerWin() : void
      {
         var dt:Number = Number(Number(NaN));
         ClockDisp.lastLevelCompleted = this.id;
         if(this.id == 12)
         {
            ClockDisp.getInstance().Freeze(311);
            fullRunFlag = true;
            (this.parent as Game).gttext.text = Date();
         }
         else if(this.id == 17)
         {
            ClockDisp.getInstance().Freeze(311);
            (this.parent as Game).gttext.text = Date();
         }
         else
         {
            ClockDisp.getInstance().Freeze(88);
         }
         this.isEnd = true;
         ClockDisp.getInstance().addEventListener("Counter",this.playerWinHandler);
         if(this.m_aim != null)
         {
            this.m_aim.play();
         }
         this.OutControl();
         switch(this.id)
         {
            case 5:
            case 11:
               break;
            default:
               this.playerBox.body.m_linearDamping = 3;
               this.playerBox.body.m_angularDamping = 3;
         }
      }
      
      public function OutControl() : void
      {
         Preloader.stageLink.removeEventListener(KeyboardEvent.KEY_DOWN,this.KeyDownHandler);
         Preloader.stageLink.removeEventListener(KeyboardEvent.KEY_UP,this.KeyUpHandler);
         this.Left = false;
         this.Right = false;
         this.Up = false;
         this.Down = false;
      }
      
      public function SetControl() : void
      {
         Preloader.stageLink.addEventListener(KeyboardEvent.KEY_DOWN,this.KeyDownHandler);
         Preloader.stageLink.addEventListener(KeyboardEvent.KEY_UP,this.KeyUpHandler);
         this.Left = false;
         this.Right = false;
         this.Up = false;
         this.Down = false;
      }
      
      public function CreateBody(param1:String, param2:String, param3:Number, param4:Number, param5:Number, param6:Array = null) : b2Body
      {
         return this.CreateBodyAt(this.m_sprite.getChildByName(param1) as Sprite,param2,param3,param4,param5,param6);
      }
      
      /** The same, for art that has no name in the level yet (the editor's blocks). */
      public function CreateBodyAt(param9:Sprite, param2:String, param3:Number, param4:Number, param5:Number, param6:Array = null) : b2Body
      {
         var _loc9_:b2BodyDef = null;
         var _loc10_:b2Body = null;
         var _loc11_:b2PolygonDef = null;
         var _loc12_:b2CircleDef = null;
         var _loc13_:int = 0;
         var _loc14_:int = 0;
         var _loc7_:Sprite = param9;
         if(_loc7_ == null)
         {
            return null;
         }
         var _loc8_:Shape = new Shape();
         _loc9_ = new b2BodyDef();
         _loc9_.position = new b2Vec2(_loc7_.x / m_physScale,_loc7_.y / m_physScale);
         _loc9_.angle = _loc7_.rotation * (Math.PI / 180);
         _loc9_.userData = _loc7_;
         _loc10_ = this.m_world.CreateBody(_loc9_);
         switch(param2)
         {
            case "Polygon":
            case "BluePolygon":
               _loc13_ = 0;
               while(_loc13_ < param6.length)
               {
                  _loc11_ = new b2PolygonDef();
                  _loc11_.vertexCount = int(param6[_loc13_].length);
                  _loc14_ = 0;
                  while(_loc14_ < _loc11_.vertexCount)
                  {
                     _loc11_.vertices[_loc14_].Set(param6[_loc13_][_loc14_][0] / m_physScale,param6[_loc13_][_loc14_][1] / m_physScale);
                     _loc14_++;
                  }
                  _loc11_.density = param3;
                  _loc11_.friction = param4;
                  _loc11_.restitution = param5;
                  _loc10_.CreateShape(_loc11_);
                  _loc13_++;
               }
               break;
            case "Circle":
               _loc12_ = new b2CircleDef();
               _loc12_.radius = param6[0] / m_physScale / 2;
               _loc12_.localPosition.Set(param6[0] / m_physScale / 2,param6[0] / m_physScale / 2);
               _loc12_.density = param3;
               _loc12_.friction = param4;
               _loc12_.restitution = param5;
               _loc10_.CreateShape(_loc12_);
         }
         _loc10_.SetMassFromShapes();
         return _loc10_;
      }
      
      /** Where the editor's levels put the ball, and where it comes back. */
      public function SetStartPosition(param1:Number, param2:Number) : void
      {
         this.playerStartPosition = new Point(param1,param2);
         if(this.playerBox != null && this.playerBox.body != null)
         {
            this.playerBox.body.SetXForm(new b2Vec2(param1 / m_physScale,param2 / m_physScale),0);
            this.playerBox.x = param1;
            this.playerBox.y = param2;
            this.m_sprite.x = -param1 + Game.stageWidth / 2;
            this.m_sprite.y = -param2 + Game.stageHeight / 2;
         }
      }
      
      /** The goal of an editor's level: the flag the ball has to reach. */
      public function SetAim(param1:MovieClip) : void
      {
         this.m_aim = param1;
      }
      
      public function GetID() : int
      {
         return this.id;
      }
      
      private function levelSoundCompleteHandler(param1:Event) : void
      {
         this.levelSoundChannel = null;
      }
      
      public function Update(param1:Event) : void
      {
         // The physics setting is read here, on the first frame of a level,
         // and never from the preloader's constructor: touching this class
         // that early is how a game ends up sitting on its first frame.
         if(!iterationsReady)
         {
            refreshIterations();
         }
         var _loc8_:int = 0;
         var _loc9_:* = undefined;
         this.m_sprite.graphics.clear();
         this.m_world.Step(m_timeStep,m_iterations);
         var _loc2_:b2Body = this.m_world.m_bodyList;
         while(_loc2_)
         {
            if(_loc2_.m_userData is Sprite && !_loc2_.IsStatic())
            {
               _loc2_.m_userData.x = _loc2_.GetPosition().x * m_physScale;
               _loc2_.m_userData.y = _loc2_.GetPosition().y * m_physScale;
               _loc2_.m_userData.rotation = _loc2_.GetAngle() * (180 / Math.PI) % 360;
            }
            _loc2_ = _loc2_.m_next;
         }
         this.m_joint.graphics.clear();
         this.m_joint.graphics.lineStyle(1,0,1);
         var _loc3_:b2Joint = this.m_world.m_jointList;
         while(_loc3_)
         {
            this.DrawJoint(_loc3_);
            _loc3_ = _loc3_.m_next;
         }
         var _loc4_:Boolean = Boolean(Boolean(this.GetBodyAtPoint(this.playerBox.body.GetPosition().x,this.playerBox.body.GetPosition().y + 0.4,true)));
         var _loc5_:Boolean = Boolean(Boolean(this.GetBodyAtPoint(this.playerBox.body.GetPosition().x - 0.2,this.playerBox.body.GetPosition().y + 0.38,true)));
         var _loc6_:Boolean = Boolean(Boolean(this.GetBodyAtPoint(this.playerBox.body.GetPosition().x + 0.2,this.playerBox.body.GetPosition().y + 0.38,true)));
         var _loc7_:b2Vec2 = this.playerBox.body.GetLinearVelocity();
         if(this.Left || this.aVariable)
         {
            this.playerBox.body.WakeUp();
            if(_loc4_ || _loc5_ || _loc6_)
            {
               if(this.playerBox.body.m_linearVelocity.x > -5)
               {
                  this.playerBox.body.SetLinearVelocity(new b2Vec2(_loc7_.x - 0.5,_loc7_.y));
               }
            }
            else if(this.playerBox.body.m_linearVelocity.x > -2.5)
            {
               this.playerBox.body.SetLinearVelocity(new b2Vec2(_loc7_.x - 0.25,_loc7_.y));
            }
         }
         if(this.Right || this.dVariable)
         {
            this.playerBox.body.WakeUp();
            if(_loc4_ || _loc5_ || _loc6_)
            {
               if(this.playerBox.body.m_linearVelocity.x < 5)
               {
                  this.playerBox.body.SetLinearVelocity(new b2Vec2(_loc7_.x + 0.5,_loc7_.y));
               }
            }
            else if(this.playerBox.body.m_linearVelocity.x < 2.5)
            {
               this.playerBox.body.SetLinearVelocity(new b2Vec2(_loc7_.x + 0.25,_loc7_.y));
            }
         }
         if(this.Up || this.wVariable)
         {
            this.playerBox.body.WakeUp();
            if(this.myContactListener.playerContactBodies.length > 0 && (_loc4_ || _loc5_ || _loc6_))
            {
               this.playerBox.body.ApplyForce(new b2Vec2(0,-65),this.playerBox.body.GetWorldCenter());
               if(Game.soundIs && !this.ballJumpSoundChannel)
               {
                  this.ballJumpSoundChannel = this.ballJumpSound.play(0,1);
                  this.ballJumpSoundChannel.addEventListener(Event.SOUND_COMPLETE,this.ballJumpCompleteHandler);
               }
            }
            else if(this.playerBox.body.m_linearVelocity.y < 0)
            {
               this.playerBox.body.ApplyForce(new b2Vec2(0,-1),this.playerBox.body.GetWorldCenter());
            }
         }
         this.aVariable = false;
         this.dVariable = false;
         this.wVariable = false;
         Tweener.addTween(this.m_sprite,{
            "x":this.m_sprite.scaleX * (0 - this.playerBox.x + Game.stageWidth / 2),
            "y":this.m_sprite.scaleY * (0 - this.playerBox.y + Game.stageHeight / 2),
            "useFrames":true,
            "time":31,
            "transition":"easeOutExpo"
         });
         if(this.backGround != null)
         {
            this.backGround.x = (0 - this.m_sprite.x) / 10 + this.backGroundStartPosition.x;
            this.backGround.y = (0 - this.m_sprite.y) / 10 + this.backGroundStartPosition.y;
         }
         if(this.m_aim != null && this.playerBox.hitTestObject(this.m_aim) && this.m_aim.currentFrame == 1 && !this.isEnd)
         {
            if(Game.soundIs && !this.levelSoundChannel)
            {
               this.levelSoundChannel = this.levelSound.play(0,1);
               this.levelSoundChannel.soundTransform = this.transformLevelSound;
               this.levelSoundChannel.addEventListener(Event.SOUND_COMPLETE,this.levelSoundCompleteHandler);
            }
            this.PlayerWin();
         }
         if(this.m_aim != null && this.m_aim.currentFrame == 20)
         {
            this.m_aim.stop();
         }
         // Sixteen `hitTestPoint` calls for every part, every frame, is what a
         // level of a thousand blocks spends its time on.  A part that cannot
         // touch the ball cannot kill it, and the ball's own box costs one
         // call per frame, so the parts are checked against that first and
         // only the ones in reach are tested point by point -- same answers,
         // a fraction of the work.
         var ballBox:Rectangle = this.playerBox.getBounds(this);
         _loc8_ = 0;
         while(_loc8_ < this.m_sprite.numChildren)
         {
            _loc9_ = this.m_sprite.getChildAt(_loc8_);
            if(_loc9_ is Shipik || _loc9_ is Ships10)
            {
               if(ballBox != null)
               {
                  var partBox:Rectangle = _loc9_.getBounds(this);
                  if(partBox == null || !partBox.intersects(ballBox))
                  {
                     _loc8_++;
                     continue;
                  }
               }
               if(this.playerBox.HitTestObjectControlPoints(_loc9_))
               {
                  if(this.playerBox.IsLive())
                  {
                     this.PlayerDie();
                  }
               }
            }
            _loc8_++;
         }
         _loc8_ = 0;
         while(_loc8_ < 5)
         {
            if(this.checkPoints[_loc8_] && this.playerBox.hitTestObject(this.checkPoints[_loc8_]) && this.checkPoints[_loc8_].currentFrame == 1)
            {
               if(_loc8_ > lastCheckNum)
               {
                  lastCheckNum = _loc8_;
                  this.playerStartPosition = new Point(this.checkPoints[_loc8_].x,this.checkPoints[_loc8_].y);
               }
               this.checkPoints[_loc8_].play();
            }
            if(this.checkPoints[_loc8_] && this.checkPoints[_loc8_].currentFrame == 5)
            {
               this.checkPoints[_loc8_].stop();
            }
            _loc8_++;
         }
      }
      
      private function playerDieHandler(param1:Event) : void
      {
         this.isLose = true;
      }
   }
}

