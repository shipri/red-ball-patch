package Levels
{
   import Box2D.Common.Math.b2Vec2;
   import Box2D.Dynamics.Joints.b2PrismaticJoint;
   import Box2D.Dynamics.Joints.b2PrismaticJointDef;
   import Box2D.Dynamics.Joints.b2RevoluteJointDef;
   import Box2D.Dynamics.b2Body;
   import King.com;
   import flash.display.MovieClip;
   import flash.events.Event;
   import flash.events.MouseEvent;
   import flash.net.URLRequest;
   import flash.net.navigateToURL;
   
   public class Level_17 extends Level
   {
      
      public var checkPoint0:MovieClip;
      
      public var checkPoint1:MovieClip;
      
      public var movePlatform1:MovieClip;
      
      public var movePlatform2:MovieClip;
      
      public var kingCrown1:MovieClip;
      
      public var kingCrown2:MovieClip;
      
      private var starBody:b2Body;
      
      private var movePlatform1Body:b2Body;
      
      public var jumpPlatform1:MovieClip;
      
      public var star:MovieClip;
      
      private var movePlatform2Body:b2Body;
      
      public var levelAim:MovieClip;
      
      public var kingLogo:com;
      
      public var killStarPart:MovieClip;
      
      private var killStarPartBody:b2Body;
      
      private var movePlatform1BodyDirection:int;
      
      private var movePlatform2BodyDirection:int;
      
      private var jumpPlatform1Joint:b2PrismaticJoint;
      
      public var backGroundMC:MovieClip;
      
      private var jumpPlatform1Body:b2Body;
      
      public function Level_17()
      {
         var _loc2_:b2PrismaticJointDef = null;
         var _loc3_:b2RevoluteJointDef = null;
         super();
         id = 17;
         kingLogo.addEventListener(MouseEvent.CLICK,kingClickHandler);
         var _loc1_:b2Body = CreateBody("kingCrown1","Polygon",0,defaultFriction,defaultRestitution,[[[686.25,10.5],[706.05,-27.4],[717.65,5.45]],[[508.8,-8.85],[505.8,112.95],[455.85,100.95],[500.65,-10.1]],[[505.8,112.95],[509.8,180.9],[429.85,146.9],[455.85,100.95]],[[509.8,180.9],[533.8,212.9],[387.85,186.9],[429.85,146.9]],[[387.85,186.9],[533.8,212.9],[-58,224.9],[-33.3,205.4],[113.95,190.9],[143.95,188.9],[343.85,186.9]],[[273.5,-120.6],[248.6,-134.35],[217,-197.85],[253.95,-198.4],[266.4,-162.65]],[[296.45,-192.45],[266.4,-162.65],[253.95,-198.4]],[[248.6,-134.35],[271.9,78.95],[222.25,-133.95],[217,-197.85]],[[175.1,-192.05],[217,-197.85],[205.15,-162.9]],[[205.15,-162.9],[217,-197.85],[222.25,-133.95],[197.8,-120.65]],[[222.25,-133.95],[271.9,78.95],[203.9,86.95]],[[271.9,78.95],[287.9,128.95],[203.9,86.95]],[[287.9,128.95],[309.9,166.9],[171.95,158.9],[203.9,86.95]],[[309.9,166.9],[343.85,186.9],[143.95,188.9],[171.95,158.9]],[[18.3,39.4],[-10.15,29.25],[5.75,-1.4]],[[-10.15,29.25],[-10.3
         ,29.3],[-47.9,-29.8],[-34.85,-69.95],[-11.3,-35.2],[5.75,-1.4]],[[31.65,-34.9],[5.75,-1.4],[-11.3,-35.2]],[[-10.3,29.3],[34,120.95],[-33.3,32.95],[-47.9,-29.8]],[[-88.65,-18.6],[-47.9,-29.8],[-55.05,6.4]],[[-55.05,6.4],[-47.9,-29.8],[-33.35,32.9],[-56.75,49.3]],[[-33.35,32.9],[-47.9,-29.8],[-33.3,32.95]],[[-33.3,32.95],[34,120.95],[-33.3,205.4]],[[34,120.95],[81.95,176.9],[-33.3,205.4]],[[81.95,176.9],[113.95,190.9],[-33.3,205.4]],[[533.8,212.9],[571.8,212.9],[629.75,402.85],[-135.95,402.85],[-58,224.9]],[[-205.45,10.5],[-237.6,5.3],[-225.25,-27.4]],[[-237.6,5.3],[-238.15,5.7],[-283.2,-45.5],[-277.7,-87.35],[-248.2,-57.5],[-225.25,-27.4]],[[-205.9,-65.05],[-225.25,-27.4],[-248.2,-57.5]],[[-238.15,5.7],[-108.55,188.9],[-257.95,14.15],[-283.2,-45.5]],[[-321.25,-27],[-283.2,-45.5],[-283.65,-8.6]],[[-283.65,-8.6],[-283.2,-45.5],[-258,14.1],[-277.45,33.95]],[[-258,14.1],[-283.2,-45.5],[-257.95,14.15]],[[-257.95,14.15],[-108.55,188.9],[-135.95,402.85]],[[-108.55,188.9],[-83.95,216.9],[-135.95
         ,402.85]],[[-83.95,216.9],[-58,224.9],[-135.95,402.85]],[[571.8,212.9],[627.75,150.9],[629.75,402.85]],[[627.75,150.9],[717.65,5.45],[736.95,13.45],[629.75,402.85]],[[717.65,5.45],[706.05,-27.4],[736.95,13.45]],[[706.05,-27.4],[686.7,-65.05],[764.45,-8.6],[758.25,33.95],[736.95,13.45]],[[764.45,-8.6],[686.7,-65.05],[729,-57.5],[764,-45.5],[801.2,-27.4],[801.05,-26.55]],[[758.5,-87.35],[764,-45.5],[729,-57.5]]]);
         CreateBody("kingCrown2","Polygon",0,defaultFriction,defaultRestitution,[[[686.25,10.5],[706.05,-27.4],[717.65,5.45]],[[516.8,68.9],[505.8,112.95],[468.85,119.45]],[[505.8,112.95],[509.8,180.9],[448.35,138.9],[468.85,119.45]],[[509.8,180.9],[533.8,212.9],[386.35,173.9],[448.35,138.9]],[[386.35,173.9],[533.8,212.9],[373,176.4]],[[373,176.4],[533.8,212.9],[352.35,176.4]],[[352.35,176.4],[533.8,212.9],[143.95,188.9],[171.95,158.9],[337.1,174.2]],[[273.5,-120.6],[248.6,-134.35],[235.5,-238.15],[253.95,-198.4],[266.4,-162.65]],[[296.45,-192.45],[266.4,-162.65],[253.95,-198.4]],[[248.6,-134.35],[273.4,78.95],[222.25,-133.95],[217,-197.85],[235.5,-238.15]],[[175.1,-192.05],[217,-197.85],[205.15,-162.9]],[[205.15,-162.9],[217,-197.85],[222.25,-133.95],[197.8,-120.65]],[[222.25,-133.95],[273.4,78.95],[203.9,86.95]],[[273.4,78.95],[290.9,127.95],[203.9,86.95]],[[290.9,127.95],[305.1,152.05],[203.9,86.95]],[[305.1,152.05],[321.9,167.4],[171.95,158.9],[203.9,86.95]],[[321.9,167.4],[337.1,174.2],[171.95
         ,158.9]],[[143.95,188.9],[533.8,212.9],[-58,224.9],[-33.3,205.4],[113.95,190.9]],[[18.3,39.4],[-10.15,29.25],[5.75,-1.4]],[[-10.15,29.25],[-10.3,29.3],[-47.9,-29.8],[-34.85,-69.95],[-11.3,-35.2],[5.75,-1.4]],[[31.65,-34.9],[5.75,-1.4],[-11.3,-35.2]],[[-10.3,29.3],[34,120.95],[-33.3,32.95],[-47.9,-29.8]],[[-88.65,-18.6],[-47.9,-29.8],[-55.05,6.4]],[[-55.05,6.4],[-47.9,-29.8],[-33.35,32.9],[-56.75,49.3]],[[-33.35,32.9],[-47.9,-29.8],[-33.3,32.95]],[[-33.3,32.95],[34,120.95],[-33.3,205.4]],[[34,120.95],[81.95,176.9],[-33.3,205.4]],[[81.95,176.9],[113.95,190.9],[-33.3,205.4]],[[533.8,212.9],[571.8,212.9],[629.75,402.85],[-135.95,402.85],[-58,224.9]],[[-205.45,10.5],[-237.6,5.3],[-225.25,-27.4]],[[-237.6,5.3],[-238.15,5.7],[-283.2,-45.5],[-277.7,-87.35],[-248.2,-57.5],[-225.25,-27.4]],[[-205.9,-65.05],[-225.25,-27.4],[-248.2,-57.5]],[[-238.15,5.7],[-108.55,188.9],[-257.95,14.15],[-283.2,-45.5]],[[-321.25,-27],[-283.2,-45.5],[-283.65,-8.6]],[[-283.65,-8.6],[-283.2,-45.5],[-258,14.1],[-277.45,33.95]]
         ,[[-258,14.1],[-283.2,-45.5],[-257.95,14.15]],[[-257.95,14.15],[-108.55,188.9],[-135.95,402.85]],[[-108.55,188.9],[-83.95,216.9],[-135.95,402.85]],[[-83.95,216.9],[-58,224.9],[-135.95,402.85]],[[571.8,212.9],[627.75,150.9],[629.75,402.85]],[[627.75,150.9],[717.65,5.45],[736.95,13.45],[629.75,402.85]],[[717.65,5.45],[706.05,-27.4],[736.95,13.45]],[[706.05,-27.4],[686.7,-65.05],[764.45,-8.6],[758.25,33.95],[736.95,13.45]],[[764.45,-8.6],[686.7,-65.05],[729,-57.5],[764,-45.5],[801.2,-27.4],[801.05,-26.55]],[[758.5,-87.35],[764,-45.5],[729,-57.5]]]);
         jumpPlatform1Body = CreateBody("jumpPlatform1","Polygon",defaultDensity,defaultFriction,defaultRestitution,[[[100,0],[100,20],[0,20],[0,0]]]);
         killStarPartBody = CreateBody("killStarPart","Polygon",0,defaultFriction,defaultRestitution,[[[-0.3,-19],[18.5,18.5],[-18.45,19.05]]]);
         starBody = CreateBody("star","Polygon",defaultDensity,defaultFriction,defaultRestitution,[[[6.35,-59.65],[19.4,-19.5],[-17.2,-24.9]],[[-17.2,-24.9],[19.4,-19.5],[-34.25,8.9],[-60.15,-24.6]],[[-34.25,8.9],[19.4,-19.5],[-4.55,34.9],[-46.8,49.7]],[[-4.55,34.9],[19.4,-19.5],[26.55,16.7],[28.25,59.6],[4.3,42.2]],[[60.15,-8.3],[26.55,16.7],[19.4,-19.5]]]);
         movePlatform1Body = CreateBody("movePlatform1","Polygon",defaultDensity,defaultFriction,defaultRestitution,[[[-40,5],[-40,-5],[40,-5],[40,5]]]);
         movePlatform2Body = CreateBody("movePlatform2","Polygon",defaultDensity,defaultFriction,defaultRestitution,[[[-40,5],[-40,-5],[40,-5],[40,5]]]);
         _loc2_ = new b2PrismaticJointDef();
         _loc3_ = new b2RevoluteJointDef();
         _loc2_.Initialize(jumpPlatform1Body,m_ground,jumpPlatform1Body.GetWorldCenter(),new b2Vec2(0,1));
         _loc2_.lowerTranslation = 0;
         _loc2_.upperTranslation = 1;
         _loc2_.enableLimit = true;
         _loc2_.maxMotorForce = 0;
         _loc2_.motorSpeed = 200;
         _loc2_.enableMotor = true;
         jumpPlatform1Joint = m_world.CreateJoint(_loc2_) as b2PrismaticJoint;
         _loc2_.Initialize(movePlatform1Body,m_ground,movePlatform1Body.GetWorldCenter(),new b2Vec2(1,0));
         _loc2_.enableLimit = false;
         _loc2_.enableMotor = false;
         m_world.CreateJoint(_loc2_);
         movePlatform1BodyDirection = 1;
         _loc2_.Initialize(movePlatform2Body,m_ground,movePlatform2Body.GetWorldCenter(),new b2Vec2(0,1));
         _loc2_.enableLimit = false;
         _loc2_.enableMotor = false;
         m_world.CreateJoint(_loc2_);
         movePlatform1BodyDirection = -1;
         _loc3_.Initialize(starBody,_loc1_,starBody.GetPosition());
         m_world.CreateJoint(_loc3_);
      }
      
      private function jumpPlatformSoundCompleteHandler(param1:Event) : void
      {
         jumpPlatformSoundChannel = null;
      }
      
      internal function kingClickHandler(param1:MouseEvent) : void
      {
         navigateToURL(new URLRequest("http://www.king.com/game/"),"_blank");
      }
      
      override public function Update(param1:Event) : void
      {
         super.Update(param1);
         if(playerBox.y > 960 || myContactListener.playerContactBodies.indexOf(killStarPartBody) != -1)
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
         starBody.SetAngularVelocity(-1);
         if(movePlatform1.x < 903)
         {
            movePlatform1BodyDirection = 1;
         }
         if(movePlatform1.x > 1123)
         {
            movePlatform1BodyDirection = -1;
         }
         movePlatform1Body.SetLinearVelocity(new b2Vec2(3 * movePlatform1BodyDirection,0));
         if(movePlatform2.y < 272)
         {
            movePlatform2BodyDirection = 1;
         }
         if(movePlatform2.y > 430)
         {
            movePlatform2BodyDirection = -1;
         }
         movePlatform2Body.SetLinearVelocity(new b2Vec2(0,3 * movePlatform2BodyDirection));
      }
   }
}

