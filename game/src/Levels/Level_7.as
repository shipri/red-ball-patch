package Levels
{
   import Box2D.Common.Math.b2Vec2;
   import Box2D.Dynamics.Joints.b2DistanceJointDef;
   import Box2D.Dynamics.Joints.b2PrismaticJoint;
   import Box2D.Dynamics.Joints.b2PrismaticJointDef;
   import Box2D.Dynamics.b2Body;
   import flash.display.MovieClip;
   import flash.events.Event;
   
   public class Level_7 extends Level
   {
      
      public static var redCheckLevel:Boolean = false;
      
      public var triangle:MovieClip;
      
      private var starBody:b2Body;
      
      public var vanna:MovieClip;
      
      private var movePlatform2Body:b2Body;
      
      public var levelAim:MovieClip;
      
      public var box11:MovieClip;
      
      public var box12:MovieClip;
      
      public var box13:MovieClip;
      
      public var box15:MovieClip;
      
      public var box16:MovieClip;
      
      public var box17:MovieClip;
      
      public var box18:MovieClip;
      
      private var bluePlatformBody:b2Body;
      
      public var box14:MovieClip;
      
      public var firstPlatform:MovieClip;
      
      public var box10:MovieClip;
      
      public var movePlatform1:MovieClip;
      
      public var movePlatform2:MovieClip;
      
      private var movePlatform2BodyDirection:int;
      
      public var star:MovieClip;
      
      public var potolok:MovieClip;
      
      private var jumpPlatform1Body:b2Body;
      
      private var redWallBody:b2Body;
      
      public var backGroundMC:MovieClip;
      
      public var endPlatform:MovieClip;
      
      private var jumpPlatform2Joint:b2PrismaticJoint;
      
      public var bigMovePlatform:MovieClip;
      
      private var movePlatform1Body:b2Body;
      
      public var jumpPlatform2:MovieClip;
      
      public var bigPlatform:MovieClip;
      
      public var shipik2:Ships10;
      
      public var shipik3:Ships10;
      
      public var shipik4:Ships10;
      
      public var kill3:Ships10;
      
      public var shipik5:Ships10;
      
      public var jumpPlatform1:MovieClip;
      
      public var shipik1:Ships10;
      
      public var kill4:Ships10;
      
      public var kill1:Ships10;
      
      public var kill2:Ships10;
      
      private var movePlatform1BodyDirection:int;
      
      public var box1:MovieClip;
      
      public var box2:MovieClip;
      
      public var box3:MovieClip;
      
      public var checkPoint1:MovieClip;
      
      public var box5:MovieClip;
      
      public var box6:MovieClip;
      
      public var box7:MovieClip;
      
      public var box8:MovieClip;
      
      public var box9:MovieClip;
      
      public var checkPoint0:MovieClip;
      
      public var box4:MovieClip;
      
      public var checkPoint2:MovieClip;
      
      private var jumpPlatform2Body:b2Body;
      
      public var blueCheck:MovieClip;
      
      private var jumpPlatform1Joint:b2PrismaticJoint;
      
      public var bluePlatform:MovieClip;
      
      public var redCheck:MovieClip;
      
      public var redWall:MovieClip;
      
      public function Level_7()
      {
         super();
         id = 7;
         CreateBody("firstPlatform","Polygon",0,defaultFriction,defaultRestitution,[[[150,0],[150,20],[0,20],[0,0]]]);
         jumpPlatform1Body = CreateBody("jumpPlatform1","Polygon",defaultDensity,defaultFriction,defaultRestitution,[[[100,0],[100,20],[0,20],[0,0]]]);
         CreateBody("bigPlatform","Polygon",0,defaultFriction,defaultRestitution,[[[228.2,-82.45],[228.2,-59.45],[-264.8,-47.45],[-264.8,-82.45]],[[-264.8,-47.45],[228.2,-59.45],[-339.8,11.55]],[[-441.75,11.55],[-339.8,11.55],[-527.75,61.5]],[[-339.8,11.55],[228.2,-59.45],[254.2,-59.45],[254.2,-36.45],[-527.75,82.5],[-527.75,61.5]],[[527.75,29],[527.75,82.5],[512.1,42.5]],[[512.1,42.5],[527.75,82.5],[492.9,51.2]],[[492.9,51.2],[527.75,82.5],[475.55,53.2]],[[527.75,82.5],[-527.75,82.5],[457.5,51.7],[475.55,53.2]],[[457.5,51.7],[-527.75,82.5],[415.55,41.25]],[[415.55,41.25],[-527.75,82.5],[309.2,8.55]],[[309.2,8.55],[-527.75,82.5],[280.2,-14.45],[309.2,-14.45]],[[280.2,-14.45],[-527.75,82.5],[254.2,-36.45],[280.2,-36.45]]]);
         var _loc1_:b2Body = _loc1_ = CreateBody("potolok","Polygon",0,defaultFriction,defaultRestitution,[[[257,-78],[257,-19],[-200,44],[-257,-10],[-257,-78]],[[-200,44],[257,-19],[205,33],[-200,78]],[[205,78],[-200,78],[205,33]]]);
         CreateBody("triangle","Polygon",0,defaultFriction,defaultRestitution,[[[-375.95,-58],[-155.95,-36.75],[257.1,31.15],[-373.9,55]],[[404,55],[-373.9,55],[257.1,31.15],[404,31.2]],[[257.1,31.15],[-155.95,-36.75],[112.1,-53.75]],[[112.1,-53.75],[-155.95,-36.75],[-0.4,-126.95]]]);
         movePlatform1Body = CreateBody("movePlatform1","Polygon",defaultDensity,defaultFriction,defaultRestitution,[[[75,-5],[75,5],[-75,5],[-75,-5]]]);
         movePlatform2Body = CreateBody("movePlatform2","Polygon",defaultDensity,defaultFriction,defaultRestitution,[[[75,-5],[75,5],[-75,5],[-75,-5]]]);
         jumpPlatform2Body = CreateBody("jumpPlatform2","Polygon",defaultDensity,defaultFriction,defaultRestitution,[[[100,0],[100,20],[0,20],[0,0]]]);
         CreateBody("vanna","Polygon",0,defaultFriction,defaultRestitution,[[[415.5,-92.5],[415.5,-59.05],[194.55,92.45],[164.55,50.45],[234.55,-92.5]],[[-156.45,-89.5],[-63.45,50.45],[-74.45,92.45],[-415.45,-59.55],[-415.45,-89.5]],[[-63.45,50.45],[164.55,50.45],[194.55,92.45],[-74.45,92.45]]]);
         redWallBody = CreateBody("redWall","Polygon",0,defaultFriction,defaultRestitution,[[[1.5,-61.5],[1.5,61.5],[-18.5,61.5],[-18.5,-61.5]]]);
         if(redCheckLevel)
         {
            DestroyBody(redWallBody);
         }
         var _loc2_:b2Body = CreateBody("bigMovePlatform","Polygon",defaultDensity,defaultFriction,defaultRestitution,[[[-75,-5],[75,-5],[75,5],[-75,5]]]);
         CreateBody("endPlatform","Polygon",0,defaultFriction,defaultRestitution,[[[150,0],[150,20],[0,20],[0,0]]]);
         var _loc3_:int = 1;
         while(_loc3_ <= 18)
         {
            CreateBody("box" + _loc3_.toString(),"Polygon",0.3,defaultFriction,defaultRestitution,[[[10,-10],[10,10],[-10,10],[-10,-10]]]);
            _loc3_++;
         }
         bluePlatformBody = CreateBody("bluePlatform","Polygon",0,defaultFriction,defaultRestitution,[[[140,0],[140,20],[0,20],[0,0]]]);
         starBody = CreateBody("star","Polygon",defaultDensity,defaultFriction,defaultRestitution,[[[-0.25,15],[2,27.85],[-2.15,27.95]],[[2,27.85],[15,29.75],[2.1,32],[-2.05,32.1],[-15,30.2],[-2.15,27.95]],[[0.2,45],[-2.05,32.1],[2.1,32]]]);
         starBody.SetAngularVelocity(-4);
         var _loc4_:b2DistanceJointDef = new b2DistanceJointDef();
         var _loc5_:b2PrismaticJointDef = new b2PrismaticJointDef();
         _loc4_.Initialize(_loc2_,m_ground,new b2Vec2(3077 / m_physScale,-190 / m_physScale),new b2Vec2(3005 / m_physScale,-305 / m_physScale));
         m_world.CreateJoint(_loc4_);
         _loc4_.Initialize(_loc2_,m_ground,new b2Vec2(2944 / m_physScale,-190 / m_physScale),new b2Vec2(2873 / m_physScale,-305 / m_physScale));
         m_world.CreateJoint(_loc4_);
         _loc4_.Initialize(starBody,_loc1_,new b2Vec2(619 / m_physScale,-51.5 / m_physScale),new b2Vec2(552 / m_physScale,-111 / m_physScale));
         m_world.CreateJoint(_loc4_);
         _loc5_.Initialize(jumpPlatform1Body,m_ground,jumpPlatform1Body.GetWorldCenter(),new b2Vec2(0,1));
         _loc5_.lowerTranslation = 0;
         _loc5_.upperTranslation = 1;
         _loc5_.enableLimit = true;
         _loc5_.maxMotorForce = 0;
         _loc5_.motorSpeed = 200;
         _loc5_.enableMotor = true;
         jumpPlatform1Joint = m_world.CreateJoint(_loc5_) as b2PrismaticJoint;
         _loc5_.Initialize(jumpPlatform2Body,m_ground,jumpPlatform2Body.GetWorldCenter(),new b2Vec2(0,1));
         _loc5_.lowerTranslation = 0;
         _loc5_.upperTranslation = 1;
         _loc5_.enableLimit = true;
         _loc5_.maxMotorForce = 0;
         _loc5_.motorSpeed = 200;
         _loc5_.enableMotor = true;
         jumpPlatform2Joint = m_world.CreateJoint(_loc5_) as b2PrismaticJoint;
         _loc5_.Initialize(movePlatform1Body,m_ground,movePlatform1Body.GetWorldCenter(),new b2Vec2(0,1));
         _loc5_.enableLimit = false;
         _loc5_.enableMotor = false;
         m_world.CreateJoint(_loc5_);
         movePlatform1BodyDirection = 1;
         _loc5_.Initialize(movePlatform2Body,m_ground,movePlatform2Body.GetWorldCenter(),new b2Vec2(1,0));
         _loc5_.enableLimit = false;
         _loc5_.enableMotor = false;
         m_world.CreateJoint(_loc5_);
         movePlatform2BodyDirection = 1;
         redCheck.stop();
         blueCheck.stop();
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
         if(playerBox.y > 500 || myContactListener.playerContactBodies.indexOf(starBody) != -1)
         {
            if(playerBox.IsLive())
            {
               PlayerDie();
            }
         }
         if(myContactListener.playerContactBodies.indexOf(jumpPlatform1Body) != -1)
         {
            jumpPlatform1Joint.SetMaxMotorForce(150);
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
         if(myContactListener.playerContactBodies.indexOf(jumpPlatform2Body) != -1)
         {
            jumpPlatform2Joint.SetMaxMotorForce(170);
            if(Game.soundIs && !jumpPlatformSoundChannel)
            {
               jumpPlatformSoundChannel = jumpPlatformSound.play(0,1);
               jumpPlatformSoundChannel.addEventListener(Event.SOUND_COMPLETE,jumpPlatformSoundCompleteHandler);
            }
         }
         else
         {
            jumpPlatform2Joint.SetMaxMotorForce(0);
         }
         if(movePlatform1.y < -30)
         {
            movePlatform1BodyDirection = 1;
         }
         if(movePlatform1.y > 115)
         {
            movePlatform1BodyDirection = -1;
         }
         movePlatform1Body.SetLinearVelocity(new b2Vec2(0,3 * movePlatform1BodyDirection));
         if(movePlatform2.x < 1495)
         {
            movePlatform2BodyDirection = 1;
         }
         if(movePlatform2.x > 1645)
         {
            movePlatform2BodyDirection = -1;
         }
         movePlatform2Body.SetLinearVelocity(new b2Vec2(3 * movePlatform2BodyDirection,0));
         if(Boolean(playerBox.hitTestObject(redCheck)) && redCheck.currentFrame == 1)
         {
            redCheck.gotoAndStop(2);
            DestroyBody(redWallBody);
            if(Game.soundIs && !checkBoxSoundChannel)
            {
               checkBoxSoundChannel = checkBoxSound.play(0,1);
               checkBoxSoundChannel.soundTransform = transformCheckBoxSound;
               checkBoxSoundChannel.addEventListener(Event.SOUND_COMPLETE,checkBoxSoundCompleteHandler);
            }
            redCheckLevel = true;
         }
         if(Boolean(playerBox.hitTestObject(blueCheck)) && blueCheck.currentFrame == 1)
         {
            blueCheck.gotoAndStop(2);
            DestroyBody(bluePlatformBody);
            if(Game.soundIs && !checkBoxSoundChannel)
            {
               checkBoxSoundChannel = checkBoxSound.play(0,1);
               checkBoxSoundChannel.soundTransform = transformCheckBoxSound;
               checkBoxSoundChannel.addEventListener(Event.SOUND_COMPLETE,checkBoxSoundCompleteHandler);
            }
         }
      }
   }
}

