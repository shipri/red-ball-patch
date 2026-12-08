package Levels
{
   import flash.display.MovieClip;
   import flash.events.Event;
   
   public class Level_1 extends Level
   {
      
      public var levelAim:MovieClip;
      
      public var barier:MovieClip;
      
      public var backGroundMC:MovieClip;
      
      public var checkPoint0:MovieClip;
      
      public var exitPlatform:MovieClip;
      
      public var startPlatform:MovieClip;
      
      public function Level_1()
      {
         super();
         id = 1;
         CreateBody("startPlatform","Polygon",0,defaultFriction,defaultRestitution,[[[200,0],[200,20],[0,20],[0,0]]]);
         CreateBody("exitPlatform","Polygon",0,defaultFriction,defaultRestitution,[[[300,0],[300,20],[0,20],[0,0]]]);
         CreateBody("barier","Polygon",0,defaultFriction,defaultRestitution,[[[0,0],[20,0],[20,50],[0,50]]]);
      }
      
      override public function Update(param1:Event) : void
      {
         super.Update(param1);
         if(playerBox.y > 550)
         {
            if(playerBox.IsLive())
            {
               PlayerDie();
            }
         }
      }
   }
}

