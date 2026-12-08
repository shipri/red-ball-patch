package Levels
{
   import Box2D.Common.Math.b2Vec2;
   import Box2D.Dynamics.Joints.b2PrismaticJoint;
   import Box2D.Dynamics.Joints.b2PrismaticJointDef;
   import Box2D.Dynamics.Joints.b2RevoluteJointDef;
   import Box2D.Dynamics.b2Body;
   import flash.display.MovieClip;
   import flash.events.Event;
   
   public class Level_16 extends Level
   {
      
      public static var isStrelka:Boolean = false;
      
      public var wrongWay:MovieClip;
      
      private var killRollBall2Direction:int = -1;
      
      public var dropPlatform:MovieClip;
      
      private var movePlatform1Body:b2Body;
      
      public var jumpPlatform1:MovieClip;
      
      private var killRollBall1Body:b2Body;
      
      private var movePlatform2Body:b2Body;
      
      public var levelAim:MovieClip;
      
      public var blueCheck1:MovieClip;
      
      public var blueCheck2:MovieClip;
      
      public var blueCheck3:MovieClip;
      
      private var axe1Body:b2Body;
      
      private var bluePlatformBody:b2Body;
      
      private var movePlatform1BodyDirection:int;
      
      private var killRollBall2Body:b2Body;
      
      public var dangerPlato:MovieClip;
      
      public var checkPoint1:MovieClip;
      
      public var checkPoint2:MovieClip;
      
      private var dropPlatformBody:b2Body;
      
      public var finishPlato:MovieClip;
      
      public var movePlatform2:MovieClip;
      
      public var checkPoint0:MovieClip;
      
      private var jumpPlatform1Body:b2Body;
      
      public var movePlatform1:MovieClip;
      
      private var movePlatform2BodyDirection:int;
      
      public var killRollBall2:MovieClip;
      
      private var jumpPlatform1Joint:b2PrismaticJoint;
      
      public var killRollBall1:MovieClip;
      
      public var plat1:MovieClip;
      
      public var plat2:MovieClip;
      
      public var backGroundMC:MovieClip;
      
      public var bluePlato:MovieClip;
      
      public var axe1:MovieClip;
      
      public var strelka:MovieClip;
      
      private var killRollBall1Direction:int = 1;
      
      public var firstPlat:MovieClip;
      
      public function Level_16()
      {
         super();
         id = 16;
         strelka.visible = isStrelka;
         CreateBody("firstPlat","Polygon",0,defaultFriction,defaultRestitution,[[[218.95,252],[-95,252],[218.95,220.05]],[[218.95,220.05],[-95,252],[-69,197.05],[245.95,197.05],[245.95,207.05]],[[-95,252],[-95,-251.95],[-69,124],[-69,197.05]],[[-95,-251.95],[217.95,-251.95],[89,151],[-69,124]],[[89,151],[217.95,-251.95],[217.95,171.95],[89,171.95]]]);
         CreateBody("plat2","Polygon",0,defaultFriction,defaultRestitution,[[[-131,10],[-131,-10],[131,-10],[131,10]]]);
         CreateBody("plat1","Polygon",0,defaultFriction,defaultRestitution,[[[-55,-10],[55,-10],[55,10],[-55,10]]]);
         movePlatform1Body = CreateBody("movePlatform1","Polygon",defaultDensity,defaultFriction,defaultRestitution,[[[-40,5],[-40,-5],[40,-5],[40,5]]]);
         movePlatform2Body = CreateBody("movePlatform2","Polygon",defaultDensity,defaultFriction,defaultRestitution,[[[-40,5],[-40,-5],[40,-5],[40,5]]]);
         jumpPlatform1Body = CreateBody("jumpPlatform1","Polygon",defaultDensity,defaultFriction,defaultRestitution,[[[100,0],[100,20],[0,20],[0,0]]]);
         CreateBody("dangerPlato","Polygon",0,defaultFriction,defaultRestitution,[[[-210,10],[-210,-10],[210,-10],[210,10]]]);
         bluePlatformBody = CreateBody("bluePlato","Polygon",0,defaultFriction,defaultRestitution,[[[-210,10],[-210,-10],[210,-10],[210,10]]]);
         dropPlatformBody = CreateBody("dropPlatform","Polygon",0,defaultFriction,defaultRestitution,[[[-62,-5],[62,-5],[62,5],[-62,5]]]);
         killRollBall1Body = CreateBody("killRollBall1","Circle",defaultDensity,defaultFriction,defaultRestitution,[50]);
         killRollBall2Body = CreateBody("killRollBall2","Circle",defaultDensity,defaultFriction,defaultRestitution,[50]);
         CreateBody("finishPlato","Polygon",0,defaultFriction,defaultRestitution,[[[74.7,-41.95],[316,-41.95],[316,42],[-13.75,22]],[[-316,22],[-13.75,22],[316,42],[-316,42]]]);
         axe1Body = CreateBody("axe1","Polygon",2 * defaultDensity,defaultFriction,defaultRestitution,[[[25.5,-1.5],[40.5,-1.5],[40.5,113.5],[25.5,113.5]],[[0.5,116.5],[25.5,113.5],[40.5,113.5],[67.5,116.5],[67.5,175.5],[0.5,175.5]]]);
         var _loc1_:b2PrismaticJointDef = new b2PrismaticJointDef();
         _loc1_.Initialize(movePlatform1Body,m_ground,movePlatform1Body.GetWorldCenter(),new b2Vec2(1,0));
         _loc1_.enableLimit = false;
         _loc1_.enableMotor = false;
         m_world.CreateJoint(_loc1_);
         movePlatform1BodyDirection = 1;
         _loc1_.Initialize(movePlatform2Body,m_ground,movePlatform2Body.GetWorldCenter(),new b2Vec2(1,0));
         _loc1_.enableLimit = false;
         _loc1_.enableMotor = false;
         m_world.CreateJoint(_loc1_);
         movePlatform2BodyDirection = 1;
         _loc1_.Initialize(jumpPlatform1Body,m_ground,jumpPlatform1Body.GetWorldCenter(),new b2Vec2(0,1));
         _loc1_.lowerTranslation = 0;
         _loc1_.upperTranslation = 1;
         _loc1_.enableLimit = true;
         _loc1_.maxMotorForce = 0;
         _loc1_.motorSpeed = 200;
         _loc1_.enableMotor = true;
         jumpPlatform1Joint = m_world.CreateJoint(_loc1_) as b2PrismaticJoint;
         var _loc2_:b2RevoluteJointDef = new b2RevoluteJointDef();
         _loc2_.Initialize(axe1Body,m_ground,new b2Vec2(2767 / m_physScale,-60 / m_physScale));
         m_world.CreateJoint(_loc2_);
         blueCheck1.stop();
         blueCheck2.stop();
         blueCheck3.stop();
      }
      
      private function checkBoxSoundCompleteHandler(param1:Event) : void
      {
         checkBoxSoundChannel = null;
      }
      
      private function jumpPlatformSoundCompleteHandler(param1:Event) : void
      {
         jumpPlatformSoundChannel = null;
      }
      
      override public function Update(param1:Event) : void
      {
         super.Update(param1);
         if(playerBox.y > 1000 || myContactListener.playerContactBodies.indexOf(killRollBall1Body) != -1 || myContactListener.playerContactBodies.indexOf(killRollBall2Body) != -1 || myContactListener.playerContactBodies.indexOf(axe1Body) != -1)
         {
            if(playerBox.IsLive())
            {
               PlayerDie();
            }
         }
         if(playerBox.hitTestObject(wrongWay))
         {
            lastCheckNum = 0;
            isStrelka = true;
         }
         if(movePlatform1.x < 457)
         {
            movePlatform1BodyDirection = 1;
         }
         if(movePlatform1.x > 787)
         {
            movePlatform1BodyDirection = -1;
         }
         movePlatform1Body.SetLinearVelocity(new b2Vec2(3 * movePlatform1BodyDirection,0));
         if(movePlatform2.x < 999)
         {
            movePlatform2BodyDirection = 1;
         }
         if(movePlatform2.x > 1350)
         {
            movePlatform2BodyDirection = -1;
         }
         movePlatform2Body.SetLinearVelocity(new b2Vec2(3 * movePlatform2BodyDirection,0));
         if(myContactListener.playerContactBodies.indexOf(jumpPlatform1Body) != -1)
         {
            jumpPlatform1Joint.SetMaxMotorForce(250);
            if(Game.soundIs && !jumpPlatformSoundChannel)
            {
               jumpPlatformSoundChannel = jumpPlatformSound.play(0,1);
               jumpPlatformSoundChannel.addEventListener(Event.SOUND_COMPLETE,jumpPlatformSoundCompleteHandler);
            }
         }
         else
         {
            jumpPlatform1Joint.SetMaxMotorForce(0);
         }
         if(Boolean(playerBox.hitTestObject(blueCheck1)) && blueCheck1.currentFrame == 1)
         {
            blueCheck1.gotoAndStop(2);
            DestroyBody(bluePlatformBody);
            if(Game.soundIs && !checkBoxSoundChannel)
            {
               checkBoxSoundChannel = checkBoxSound.play(0,1);
               checkBoxSoundChannel.soundTransform = transformCheckBoxSound;
               checkBoxSoundChannel.addEventListener(Event.SOUND_COMPLETE,checkBoxSoundCompleteHandler);
            }
         }
         if(Boolean(playerBox.hitTestObject(blueCheck2)) && blueCheck2.currentFrame == 1)
         {
            blueCheck2.gotoAndStop(2);
            DestroyBody(bluePlatformBody);
            if(Game.soundIs && !checkBoxSoundChannel)
            {
               checkBoxSoundChannel = checkBoxSound.play(0,1);
               checkBoxSoundChannel.soundTransform = transformCheckBoxSound;
               checkBoxSoundChannel.addEventListener(Event.SOUND_COMPLETE,checkBoxSoundCompleteHandler);
            }
         }
         if(Boolean(playerBox.hitTestObject(blueCheck3)) && blueCheck3.currentFrame == 1)
         {
            blueCheck3.gotoAndStop(2);
            DestroyBody(bluePlatformBody);
            if(Game.soundIs && !checkBoxSoundChannel)
            {
               checkBoxSoundChannel = checkBoxSound.play(0,1);
               checkBoxSoundChannel.soundTransform = transformCheckBoxSound;
               checkBoxSoundChannel.addEventListener(Event.SOUND_COMPLETE,checkBoxSoundCompleteHandler);
            }
         }
         if(myContactListener.playerContactBodies.indexOf(dropPlatformBody) != -1)
         {
            m_world.DestroyBody(dropPlatformBody);
            dropPlatformBody = CreateBody("dropPlatform","Polygon",3 * defaultDensity,defaultFriction,defaultRestitution,[[[-62,-5],[62,-5],[62,5],[-62,5]]]);
         }
         if(killRollBall1.x < 1450)
         {
            killRollBall1Direction = 1;
         }
         if(killRollBall1.x > 1750)
         {
            killRollBall1Direction = -1;
         }
         killRollBall1Body.SetAngularVelocity(5 * killRollBall1Direction);
         if(killRollBall2.x < 2120)
         {
            killRollBall2Direction = 1;
         }
         if(killRollBall2.x > 2495)
         {
            killRollBall2Direction = -1;
         }
         killRollBall2Body.SetAngularVelocity(5 * killRollBall2Direction);
      }
   }
}

