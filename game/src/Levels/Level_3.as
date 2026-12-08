package Levels
{
   import Box2D.Common.Math.b2Vec2;
   import Box2D.Dynamics.Joints.b2PrismaticJointDef;
   import Box2D.Dynamics.b2Body;
   import flash.display.MovieClip;
   import flash.events.Event;
   
   public class Level_3 extends Level
   {
      
      public var shipPlatform1:MovieClip;
      
      public var firstPlatform:MovieClip;
      
      public var checkPoint0:MovieClip;
      
      public var shipPlatform2:MovieClip;
      
      public var movePlatform1:MovieClip;
      
      public var movePlatform2:MovieClip;
      
      private var movePlatform1Body:b2Body;
      
      private var movePlatform2Body:b2Body;
      
      public var checkPoint1:MovieClip;
      
      public var levelAim:MovieClip;
      
      public var backGroundMC:MovieClip;
      
      private var movePlatform1BodyDirection:int;
      
      public var exitPlatform:MovieClip;
      
      public var ship1:Ships10;
      
      public var ship2:Ships10;
      
      public var ship3:Ships10;
      
      private var movePlatform2BodyDirection:int;
      
      public function Level_3()
      {
         super();
         id = 3;
         CreateBody("firstPlatform","Polygon",0,defaultFriction,defaultRestitution,[[[150,0],[150,20],[0,20],[0,0]]]);
         CreateBody("shipPlatform1","Polygon",0,defaultFriction,defaultRestitution,[[[250,0],[250,20],[0,20],[0,0]]]);
         CreateBody("shipPlatform2","Polygon",0,defaultFriction,defaultRestitution,[[[250,0],[250,20],[0,20],[0,0]]]);
         movePlatform1Body = CreateBody("movePlatform1","Polygon",defaultDensity,defaultFriction,defaultRestitution,[[[150,0],[150,10],[0,10],[0,0]]]);
         movePlatform2Body = CreateBody("movePlatform2","Polygon",defaultDensity,defaultFriction,defaultRestitution,[[[150,0],[150,10],[0,10],[0,0]]]);
         CreateBody("exitPlatform","Polygon",0,defaultFriction,defaultRestitution,[[[450,0],[450,20],[0,20],[0,0]]]);
         var _loc1_:b2PrismaticJointDef = new b2PrismaticJointDef();
         _loc1_.Initialize(movePlatform1Body,m_ground,movePlatform1Body.GetWorldCenter(),new b2Vec2(0,1));
         _loc1_.enableLimit = false;
         _loc1_.enableMotor = false;
         m_world.CreateJoint(_loc1_);
         movePlatform1BodyDirection = 1;
         _loc1_.Initialize(movePlatform2Body,m_ground,movePlatform2Body.GetWorldCenter(),new b2Vec2(0,1));
         _loc1_.enableLimit = false;
         _loc1_.enableMotor = false;
         m_world.CreateJoint(_loc1_);
         movePlatform2BodyDirection = 1;
      }
      
      override public function Update(param1:Event) : void
      {
         super.Update(param1);
         if(playerBox.y > 650)
         {
            if(playerBox.IsLive())
            {
               PlayerDie();
            }
         }
         if(movePlatform1.y < 270)
         {
            movePlatform1BodyDirection = 1;
         }
         if(movePlatform1.y > 425)
         {
            movePlatform1BodyDirection = -1;
         }
         movePlatform1Body.SetLinearVelocity(new b2Vec2(0,3 * movePlatform1BodyDirection));
         if(movePlatform2.y < 116)
         {
            movePlatform2BodyDirection = 1;
         }
         if(movePlatform2.y > 271)
         {
            movePlatform2BodyDirection = -1;
         }
         movePlatform2Body.SetLinearVelocity(new b2Vec2(0,3 * movePlatform2BodyDirection));
      }
   }
}

