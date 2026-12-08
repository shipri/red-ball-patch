package Levels
{
   import Box2D.Common.Math.b2Vec2;
   import Box2D.Dynamics.Joints.b2DistanceJointDef;
   import Box2D.Dynamics.Joints.b2PrismaticJointDef;
   import Box2D.Dynamics.Joints.b2RevoluteJointDef;
   import Box2D.Dynamics.b2Body;
   import flash.display.MovieClip;
   import flash.events.Event;
   
   public class Level_9 extends Level
   {
      
      private var firstCrankBody:b2Body;
      
      public var jumpBall1:MovieClip;
      
      public var jumpBall2:MovieClip;
      
      private var greenPlatformBodyDirection:int = 1;
      
      public var greenCheck1:MovieClip;
      
      public var greenCheck2:MovieClip;
      
      public var greenCheck3:MovieClip;
      
      public var bridgeElement10:MovieClip;
      
      public var jumpBall3:MovieClip;
      
      public var greenPlatform:MovieClip;
      
      public var killRollBall:MovieClip;
      
      public var levelAim:MovieClip;
      
      public var finishPlatform:MovieClip;
      
      private var killRollBallDirection:int = 1;
      
      public var middlePlatform:MovieClip;
      
      private var boomCrankBody:b2Body;
      
      public var upPlatform:MovieClip;
      
      public var firstCrank:MovieClip;
      
      public var firstBigPlatform:MovieClip;
      
      public var checkPoint1:MovieClip;
      
      public var checkPoint3:MovieClip;
      
      public var checkPoint0:MovieClip;
      
      public var checkPoint2:MovieClip;
      
      private var greenPlatformBody:b2Body;
      
      public var bridgeElement1:MovieClip;
      
      public var bridgeElement2:MovieClip;
      
      public var bridgeElement3:MovieClip;
      
      public var bridgeElement4:MovieClip;
      
      public var bridgeElement5:MovieClip;
      
      public var bridgeElement6:MovieClip;
      
      public var backGroundMC:MovieClip;
      
      public var bridgeElement8:MovieClip;
      
      public var bridgeElement9:MovieClip;
      
      public var lowPlatform:MovieClip;
      
      public var bridgeElement7:MovieClip;
      
      public var low2Platform:MovieClip;
      
      public var boomCrank:MovieClip;
      
      private var killRollBallBody:b2Body;
      
      public var secondCrank:MovieClip;
      
      public function Level_9()
      {
         super();
         id = 9;
         firstCrankBody = CreateBody("firstCrank","Polygon",defaultDensity,defaultFriction,defaultRestitution,[[[6.8,-7.65],[6.8,7.35],[-73.2,7.35],[-73.2,-7.65]]]);
         var _loc1_:b2Body = CreateBody("secondCrank","Polygon",defaultDensity,defaultFriction,defaultRestitution,[[[7.2,-6.6],[7.2,8.4],[-142.8,8.4],[-142.8,-6.6]]]);
         boomCrankBody = CreateBody("boomCrank","Polygon",defaultDensity,defaultFriction,defaultRestitution,[[[5,-15],[5,15],[-53.5,15],[-64.25,-0.25],[-53.5,-15]]]);
         CreateBody("firstBigPlatform","Polygon",0,defaultFriction,defaultRestitution,[[[1327.45,378.95],[1327.45,400.95],[0,400.95],[1121.45,378.95]],[[1121.45,361.95],[1121.45,378.95],[1103.9,361.9]],[[1103.9,342.9],[1103.9,361.9],[1085.9,342.9]],[[1085.9,323.95],[1085.9,342.9],[1067.9,323.95]],[[1085.9,342.9],[1103.9,361.9],[953.4,251.95],[1067.9,323.95]],[[1067.9,304.95],[1067.9,323.95],[1049.9,304.95]],[[1049.9,281.95],[1049.9,304.95],[1029.05,281.95]],[[1029.05,281.95],[1049.9,304.95],[953.4,251.95],[1001.6,251.95]],[[1049.9,304.95],[1067.9,323.95],[953.4,251.95]],[[1103.9,361.9],[1121.45,378.95],[953.4,281.95],[953.4,251.95]],[[953.4,281.95],[1121.45,378.95],[896.9,281.95]],[[896.9,281.95],[1121.45,378.95],[850.9,280.95]],[[850.9,280.95],[1121.45,378.95],[800.9,273.95]],[[800.9,273.95],[1121.45,378.95],[0,400.95],[777.95,266.95]],[[441.95,57],[458.95,117],[190,46]],[[458.95,117],[755.95,257.95],[190,46]],[[755.95,257.95],[777.95,266.95],[0,400.95],[0,0],[190,46]],[[196,20],[190,46],[0,0]]]);
         greenPlatformBody = CreateBody("greenPlatform","Polygon",defaultDensity,defaultFriction,defaultRestitution,[[[49,-5],[49,5],[-49,5],[-49,-5]]]);
         var _loc2_:b2Body = CreateBody("lowPlatform","Polygon",0,defaultFriction,defaultRestitution,[[[-581.95,-109.1],[-522.95,-109.1],[-522.95,-9],[-705.95,-35]],[[-795.95,-35],[-705.95,-35],[-522.95,-9],[-795.95,-9]]]);
         var _loc3_:b2Body = CreateBody("low2Platform","Polygon",0,defaultFriction,defaultRestitution,[[[286.95,-10.95],[399.95,-10.95],[286.95,14.05]],[[262.95,14.05],[286.95,14.05],[262.95,37.05]],[[286.95,14.05],[399.95,-10.95],[262.95,37.05]],[[239.95,37.05],[262.95,37.05],[239.95,59.05]],[[262.95,37.05],[399.95,-10.95],[239.95,59.05]],[[215,59.05],[239.95,59.05],[215,82]],[[239.95,59.05],[399.95,-10.95],[399.95,113],[215,82]],[[-399.95,-112.95],[-288,-112.95],[-318,-13],[-399.95,-13]],[[-288,-112.95],[-288,82],[-318,113],[-318,-13]],[[-288,82],[215,82],[399.95,113],[-318,113]]]);
         CreateBody("upPlatform","Polygon",0,defaultFriction,defaultRestitution,[[[163,-58],[163,-26],[29,1.5],[-162.95,-58]],[[-162.95,47],[-162.95,-58],[29,1.5],[29,58],[-150.95,58]]]);
         CreateBody("middlePlatform","Polygon",0,defaultFriction,defaultRestitution,[[[-48.6,-81.9],[-48.6,-26.05],[-96,81.9],[-96,-81.9]],[[-96,81.9],[-48.6,-26.05],[96,-9.05],[96,81.9]]]);
         CreateBody("finishPlatform","Polygon",0,defaultFriction,defaultRestitution,[[[-58,-12.5],[58,-12.5],[58,12.5],[-58,12.5]]]);
         var _loc4_:b2Body = CreateBody("bridgeElement1","Polygon",defaultDensity,defaultFriction,defaultRestitution,[[[-4,-4],[56,-4],[56,4],[-4,4]]]);
         var _loc5_:b2Body = CreateBody("bridgeElement2","Polygon",defaultDensity,defaultFriction,defaultRestitution,[[[-4,-4],[56,-4],[56,4],[-4,4]]]);
         var _loc6_:b2Body = CreateBody("bridgeElement3","Polygon",defaultDensity,defaultFriction,defaultRestitution,[[[-4,-4],[56,-4],[56,4],[-4,4]]]);
         var _loc7_:b2Body = CreateBody("bridgeElement4","Polygon",defaultDensity,defaultFriction,defaultRestitution,[[[-4,-4],[56,-4],[56,4],[-4,4]]]);
         var _loc8_:b2Body = CreateBody("bridgeElement5","Polygon",defaultDensity,defaultFriction,defaultRestitution,[[[-4,-4],[56,-4],[56,4],[-4,4]]]);
         var _loc9_:b2Body = CreateBody("bridgeElement6","Polygon",defaultDensity,defaultFriction,defaultRestitution,[[[-4,-4],[56,-4],[56,4],[-4,4]]]);
         var _loc10_:b2Body = CreateBody("bridgeElement7","Polygon",defaultDensity,defaultFriction,defaultRestitution,[[[-4,-4],[56,-4],[56,4],[-4,4]]]);
         var _loc11_:b2Body = CreateBody("bridgeElement8","Polygon",defaultDensity,defaultFriction,defaultRestitution,[[[-4,-4],[56,-4],[56,4],[-4,4]]]);
         var _loc12_:b2Body = CreateBody("bridgeElement9","Polygon",defaultDensity,defaultFriction,defaultRestitution,[[[-4,-4],[56,-4],[56,4],[-4,4]]]);
         var _loc13_:b2Body = CreateBody("bridgeElement10","Polygon",defaultDensity,defaultFriction,defaultRestitution,[[[-4,-4],[56,-4],[56,4],[-4,4]]]);
         killRollBallBody = CreateBody("killRollBall","Circle",defaultDensity,defaultFriction,defaultRestitution,[50]);
         var _loc14_:b2Body = CreateBody("jumpBall1","Circle",defaultDensity,defaultFriction,defaultRestitution,[75]);
         var _loc15_:b2Body = CreateBody("jumpBall2","Circle",defaultDensity,defaultFriction,defaultRestitution,[75]);
         var _loc16_:b2Body = CreateBody("jumpBall3","Circle",defaultDensity,defaultFriction,defaultRestitution,[75]);
         var _loc17_:b2DistanceJointDef = new b2DistanceJointDef();
         var _loc18_:b2RevoluteJointDef = new b2RevoluteJointDef();
         var _loc19_:b2PrismaticJointDef = new b2PrismaticJointDef();
         _loc19_.Initialize(greenPlatformBody,m_ground,greenPlatformBody.GetWorldCenter(),new b2Vec2(1,0));
         m_world.CreateJoint(_loc19_);
         _loc18_.Initialize(_loc2_,_loc4_,_loc4_.GetPosition());
         m_world.CreateJoint(_loc18_);
         _loc18_.Initialize(_loc4_,_loc5_,_loc5_.GetPosition());
         m_world.CreateJoint(_loc18_);
         _loc18_.Initialize(_loc5_,_loc6_,_loc6_.GetPosition());
         m_world.CreateJoint(_loc18_);
         _loc18_.Initialize(_loc6_,_loc7_,_loc7_.GetPosition());
         m_world.CreateJoint(_loc18_);
         _loc18_.Initialize(_loc7_,_loc8_,_loc8_.GetPosition());
         m_world.CreateJoint(_loc18_);
         _loc18_.Initialize(_loc8_,_loc9_,_loc9_.GetPosition());
         m_world.CreateJoint(_loc18_);
         _loc18_.Initialize(_loc9_,_loc10_,_loc10_.GetPosition());
         m_world.CreateJoint(_loc18_);
         _loc18_.Initialize(_loc10_,_loc11_,_loc11_.GetPosition());
         m_world.CreateJoint(_loc18_);
         _loc18_.Initialize(_loc11_,_loc12_,_loc12_.GetPosition());
         m_world.CreateJoint(_loc18_);
         _loc18_.Initialize(_loc12_,_loc13_,_loc13_.GetPosition());
         m_world.CreateJoint(_loc18_);
         _loc18_.Initialize(_loc13_,_loc3_,new b2Vec2(_loc13_.GetPosition().x + 50 / m_physScale,_loc13_.GetPosition().y));
         m_world.CreateJoint(_loc18_);
         _loc18_.Initialize(firstCrankBody,m_ground,firstCrankBody.GetPosition());
         _loc18_.motorSpeed = 1.8 * Math.PI;
         _loc18_.maxMotorTorque = 5000;
         _loc18_.enableMotor = true;
         m_world.CreateJoint(_loc18_);
         _loc18_.enableMotor = false;
         _loc18_.Initialize(_loc1_,firstCrankBody,_loc1_.GetPosition());
         m_world.CreateJoint(_loc18_);
         _loc18_.Initialize(boomCrankBody,_loc1_,boomCrankBody.GetPosition());
         m_world.CreateJoint(_loc18_);
         _loc19_.Initialize(boomCrankBody,m_ground,boomCrankBody.GetWorldCenter(),new b2Vec2(1,0));
         m_world.CreateJoint(_loc19_);
         _loc17_.Initialize(_loc14_,m_ground,new b2Vec2(2236 / m_physScale,63 / m_physScale),new b2Vec2(2172 / m_physScale,-56 / m_physScale));
         m_world.CreateJoint(_loc17_);
         _loc17_.Initialize(_loc15_,m_ground,new b2Vec2(2370 / m_physScale,63 / m_physScale),new b2Vec2(2435 / m_physScale,-56 / m_physScale));
         m_world.CreateJoint(_loc17_);
         _loc17_.Initialize(_loc16_,m_ground,new b2Vec2(2761 / m_physScale,63 / m_physScale),new b2Vec2(2698 / m_physScale,-56 / m_physScale));
         m_world.CreateJoint(_loc17_);
         greenCheck1.stop();
         greenCheck2.stop();
         greenCheck3.stop();
      }
      
      private function checkBoxSoundCompleteHandler(param1:Event) : void
      {
         checkBoxSoundChannel = null;
      }
      
      override public function Update(param1:Event) : void
      {
         super.Update(param1);
         if(playerBox.y > 530 || myContactListener.playerContactBodies.indexOf(killRollBallBody) != -1 || myContactListener.playerContactBodies.indexOf(boomCrankBody) != -1)
         {
            if(playerBox.IsLive())
            {
               PlayerDie();
            }
         }
         if(greenPlatform.x < 55)
         {
            greenPlatformBodyDirection = 1;
         }
         if(greenPlatform.x > 387)
         {
            greenPlatformBodyDirection = -1;
         }
         greenPlatformBody.SetLinearVelocity(new b2Vec2(2 * greenPlatformBodyDirection,0));
         if(Boolean(playerBox.hitTestObject(greenCheck1)) && greenCheck1.currentFrame == 1)
         {
            greenCheck1.gotoAndStop(2);
            DestroyBody(greenPlatformBody);
            if(Game.soundIs && !checkBoxSoundChannel)
            {
               checkBoxSoundChannel = checkBoxSound.play(0,1);
               checkBoxSoundChannel.soundTransform = transformCheckBoxSound;
               checkBoxSoundChannel.addEventListener(Event.SOUND_COMPLETE,checkBoxSoundCompleteHandler);
            }
         }
         if(Boolean(playerBox.hitTestObject(greenCheck2)) && greenCheck2.currentFrame == 1)
         {
            greenCheck2.gotoAndStop(2);
            DestroyBody(greenPlatformBody);
            if(Game.soundIs && !checkBoxSoundChannel)
            {
               checkBoxSoundChannel = checkBoxSound.play(0,1);
               checkBoxSoundChannel.soundTransform = transformCheckBoxSound;
               checkBoxSoundChannel.addEventListener(Event.SOUND_COMPLETE,checkBoxSoundCompleteHandler);
            }
         }
         if(Boolean(playerBox.hitTestObject(greenCheck3)) && greenCheck3.currentFrame == 1)
         {
            greenCheck3.gotoAndStop(2);
            DestroyBody(greenPlatformBody);
            if(Game.soundIs && !checkBoxSoundChannel)
            {
               checkBoxSoundChannel = checkBoxSound.play(0,1);
               checkBoxSoundChannel.soundTransform = transformCheckBoxSound;
               checkBoxSoundChannel.addEventListener(Event.SOUND_COMPLETE,checkBoxSoundCompleteHandler);
            }
         }
         if(killRollBall.x < 740)
         {
            killRollBallDirection = 1;
         }
         if(killRollBall.x > 1200)
         {
            killRollBallDirection = -1;
         }
         killRollBallBody.SetAngularVelocity(5 * killRollBallDirection);
      }
   }
}

