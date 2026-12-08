package Levels
{
   import Box2D.Common.Math.b2Vec2;
   import Box2D.Dynamics.Joints.b2PrismaticJointDef;
   import Box2D.Dynamics.Joints.b2RevoluteJointDef;
   import Box2D.Dynamics.b2Body;
   import caurina.transitions.Tweener;
   import flash.display.MovieClip;
   import flash.events.Event;
   
   public class Level_15 extends Level
   {
      
      public var luk:MovieClip;
      
      public var rampa2:MovieClip;
      
      public var redGate:MovieClip;
      
      public var shopLeftSide:MovieClip;
      
      public var skateWheel11:MovieClip;
      
      public var skateWheel12:MovieClip;
      
      private var movePlatformBody:b2Body;
      
      public var levelAim:MovieClip;
      
      public var shopRightSide:MovieClip;
      
      private var redGateBody:b2Body;
      
      public var money:MovieClip;
      
      public var checkPoint0:MovieClip;
      
      public var checkPoint1:MovieClip;
      
      public var checkPoint2:MovieClip;
      
      private var shopLeftSideBody:b2Body;
      
      public var finishPlat:MovieClip;
      
      public var barier:MovieClip;
      
      public var movePlatform:MovieClip;
      
      public var skateBoard1:MovieClip;
      
      public var step2:MovieClip;
      
      public var step3:MovieClip;
      
      public var step1:MovieClip;
      
      public var killLine:MovieClip;
      
      public var backGroundMC:MovieClip;
      
      public var underShop:MovieClip;
      
      public var redCheck:MovieClip;
      
      private var movePlatformBodyDirection:int;
      
      public function Level_15()
      {
         super();
         id = 15;
         CreateBody("rampa2","Polygon",0,defaultFriction,defaultRestitution,[[[-543.75,-135.5],[-487.75,-116.5],[-147.8,14.5],[-24.8,89.05],[-128.4,77.55],[-659.1,-3.15],[-866.95,-54.4],[-866.95,-170],[-766.65,-170],[-726.65,-167.5],[-630.7,-154.5],[-588.65,-146.5]],[[-1606.85,-54.4],[-866.95,-54.4],[-659.1,-3.15],[-1606.85,-3.15]],[[291.95,40.05],[291.95,89.05],[281.45,45.05]],[[281.45,45.05],[291.95,89.05],[267.95,49.55]],[[267.95,49.55],[291.95,89.05],[252,52.55]],[[291.95,89.05],[-24.8,89.05],[227.5,55.05],[252,52.55]],[[227.5,55.05],[-24.8,89.05],[163.45,57.5]],[[163.45,57.5],[-24.8,89.05],[142.45,57.5]],[[142.45,57.5],[-24.8,89.05],[46.45,51.55]],[[46.45,51.55],[-24.8,89.05],[-13.55,44.55]],[[-13.55,44.55],[-24.8,89.05],[-75.8,33.5],[-41.05,39.65]],[[-75.8,33.5],[-24.8,89.05],[-121.3,22.5]],[[-121.3,22.5],[-24.8,89.05],[-147.8,14.5]]]);
         shopLeftSideBody = CreateBody("shopLeftSide","Polygon",0,defaultFriction,defaultRestitution,[[[81.95,-91.5],[81.95,-53.5],[-230.7,-53.5],[-263,-91.5]],[[182.95,91.5],[-263,91.5],[-230.7,81.75],[182.95,81.75]],[[-263,91.5],[-263,-91.5],[-230.7,-53.5],[-230.7,81.75]]]);
         CreateBody("shopRightSide","Polygon",0,defaultFriction,defaultRestitution,[[[105.35,-10.9],[105.35,-48.7],[175.45,-48.7],[153.35,-10.9]],[[-175.5,20.95],[153.35,20.95],[175.45,48.7],[-175.5,48.7]],[[153.35,20.95],[153.35,-10.9],[175.45,-48.7],[175.45,48.7]]]);
         CreateBody("step1","Polygon",0,defaultFriction,defaultRestitution,[[[14.75,-3.5],[14.75,3.5],[-14.75,3.5],[-14.75,-3.5]]]);
         CreateBody("step2","Polygon",0,defaultFriction,defaultRestitution,[[[14.75,-3.5],[14.75,3.5],[-14.75,3.5],[-14.75,-3.5]]]);
         CreateBody("step3","Polygon",0,defaultFriction,defaultRestitution,[[[14.75,-3.5],[14.75,3.5],[-14.75,3.5],[-14.75,-3.5]]]);
         redGateBody = CreateBody("redGate","Polygon",0,defaultFriction,defaultRestitution,[[[-4,-77.65],[4,-77.65],[4,5.35],[-4,5.35]]]);
         CreateBody("finishPlat","Polygon",0,defaultFriction,defaultRestitution,[[[-160,-87.5],[-115,-61.5],[-160,0]],[[-115,-61.5],[-99,-56],[-160,0]],[[160,0],[-160,0],[-62,-48],[160,-48]],[[-62,-48],[-160,0],[-80.3,-50.5]],[[-80.3,-50.5],[-160,0],[-99,-56]]]);
         CreateBody("barier","Polygon",0,defaultFriction,defaultRestitution,[[[0,0],[20,0],[20,50],[0,50]]]);
         movePlatformBody = CreateBody("movePlatform","Polygon",defaultDensity,defaultFriction,defaultRestitution,[[[30,-21],[30,-11],[-30,-11],[-30,-21]]]);
         CreateBody("underShop","Polygon",0,defaultFriction,defaultRestitution,[[[-353.55,42.3],[-353.55,-42.3],[353.6,-42.3],[353.6,42.3]]]);
         if(lastCheckNum == 0)
         {
            CreateBody("luk","Polygon",defaultDensity / 3,defaultFriction / 3,defaultRestitution,[[[-20,2],[-20,-2],[20,-2],[20,2]]]);
         }
         else
         {
            m_sprite.removeChild(luk);
         }
         var _loc1_:b2Body = CreateBody("skateBoard1","Polygon",defaultDensity,defaultFriction,defaultRestitution,[[[-19.6,-31.95],[-14.9,-31.95],[-16.3,-30],[-19.6,-30]],[[-14.9,-31.95],[-7.05,-3.2],[-11.7,0.3],[-16.3,-30]],[[-7.05,-3.2],[9.9,-3.2],[14.55,0.3],[-11.7,0.3]],[[9.9,-3.2],[15.4,-12],[16.7,-12],[14.55,0.3]]]);
         var _loc2_:b2Body = CreateBody("skateWheel11","Circle",defaultDensity,defaultFriction,defaultRestitution,[6]);
         var _loc3_:b2Body = CreateBody("skateWheel12","Circle",defaultDensity,defaultFriction,defaultRestitution,[6]);
         var _loc4_:b2PrismaticJointDef = new b2PrismaticJointDef();
         _loc4_.Initialize(movePlatformBody,m_ground,movePlatformBody.GetWorldCenter(),new b2Vec2(0,1));
         m_world.CreateJoint(_loc4_);
         movePlatformBodyDirection = 1;
         var _loc5_:b2RevoluteJointDef = new b2RevoluteJointDef();
         _loc5_.Initialize(_loc1_,_loc2_,new b2Vec2(_loc2_.GetPosition().x + 3 / m_physScale,_loc2_.GetPosition().y + 3 / m_physScale));
         m_world.CreateJoint(_loc5_);
         _loc5_.Initialize(_loc1_,_loc3_,new b2Vec2(_loc3_.GetPosition().x + 3 / m_physScale,_loc3_.GetPosition().y + 3 / m_physScale));
         m_world.CreateJoint(_loc5_);
         redCheck.stop();
      }
      
      private function checkBoxSoundCompleteHandler(param1:Event) : void
      {
         checkBoxSoundChannel = null;
      }
      
      override public function Update(param1:Event) : void
      {
         var _loc2_:b2RevoluteJointDef = null;
         super.Update(param1);
         if(playerBox.y > 860 || Boolean(playerBox.hitTestObject(killLine)))
         {
            if(playerBox.IsLive())
            {
               PlayerDie();
            }
         }
         if(Boolean(playerBox.hitTestObject(redCheck)) && redCheck.currentFrame == 1)
         {
            redCheck.gotoAndStop(2);
            m_world.DestroyBody(redGateBody);
            redGateBody = CreateBody("redGate","Polygon",defaultDensity,defaultFriction,defaultRestitution,[[[-4,-77.65],[4,-77.65],[4,5.35],[-4,5.35]]]);
            _loc2_ = new b2RevoluteJointDef();
            _loc2_.Initialize(shopLeftSideBody,redGateBody,redGateBody.GetPosition());
            m_world.CreateJoint(_loc2_);
            redGateBody.SetAngularVelocity(3);
            if(Game.soundIs && !checkBoxSoundChannel)
            {
               checkBoxSoundChannel = checkBoxSound.play(0,1);
               checkBoxSoundChannel.addEventListener(Event.SOUND_COMPLETE,checkBoxSoundCompleteHandler);
            }
         }
         if(movePlatform.y < 211)
         {
            movePlatformBodyDirection = 1;
         }
         if(movePlatform.y > 368)
         {
            movePlatformBodyDirection = -1;
         }
         movePlatformBody.SetLinearVelocity(new b2Vec2(0,3 * movePlatformBodyDirection));
         if(killLine.x < 73)
         {
            killLine.x = 387;
         }
         else
         {
            killLine.x -= 4;
         }
         if(playerBox.hitTestObject(money))
         {
            Tweener.addTween(money,{
               "scaleX":0,
               "scaleY":0,
               "time":0.3,
               "transition":"easeOutQuint"
            });
         }
      }
   }
}

