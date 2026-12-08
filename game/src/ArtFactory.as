package
{
   import flash.display.DisplayObject;
   import flash.display.MovieClip;
   import flash.events.Event;
   import Levels.Level;
   import Levels.Level_1;
   import Levels.Level_2;
   import Levels.Level_3;
   import Levels.Level_4;
   import Levels.Level_5;
   import Levels.Level_6;
   import Levels.Level_7;
   import Levels.Level_8;
   import Levels.Level_9;
   import Levels.Level_10;
   import Levels.Level_11;
   import Levels.Level_12;
   import Levels.Level_13;
   import Levels.Level_14;
   import Levels.Level_15;
   import Levels.Level_16;
   import Levels.Level_17;

   /**
    * The game's blocks, as clip art you can have as many of as you like.
    *
    * A level's pieces are timeline children of the level clip -- plain
    * symbols with no class of their own, so one cannot simply be copied.  What
    * can be done is to make another level: `new Level_7()` is a fresh set of
    * that level's art.  So each block is taken out of a throwaway level
    * instance, which is then culled (its keyboard listeners removed and its
    * world dropped), and the pieces are pooled per level, ready for the next
    * one.
    *
    * Nothing here depends on the art having a class, and nothing writes to
    * the originals: the levels that ship with the game are untouched.
    */
   public class ArtFactory
   {
      private static var pools:Object = {};

      public static function take(level:int, name:String) : MovieClip
      {
         var star:Boolean = name.charAt(name.length - 1) == "*";
         var pool:Array = poolFor(level, name);
         if(pool.length == 0)
         {
            harvest(level);
            if(star)
            {
               gather(level, name.substring(0, name.length - 1));
            }
            pool = poolFor(level, name);
         }
         if(pool.length == 0)
         {
            return null;
         }
         return pool.pop() as MovieClip;
      }

      /**
       * A block whose level names it at run time ("box" + i): the level has
       * box0, box1, ... and they are all the same block, so everything the
       * last harvest found under that prefix becomes one pool.
       */
      private static function gather(level:int, prefix:String) : void
      {
         var byLevel:Object = pools[level];
         if(byLevel == null)
         {
            return;
         }
         var pool:Array = poolFor(level, prefix + "*");
         for(var key:String in byLevel)
         {
            if(key.length > prefix.length && key.indexOf(prefix) == 0 && key.charAt(key.length - 1) != "*")
            {
               var found:Array = byLevel[key] as Array;
               while(found.length > 0)
               {
                  pool.push(found.pop());
               }
            }
         }
      }

      /** Give a clip back, for a thumbnail that only borrowed it. */
      public static function put(level:int, name:String, clip:MovieClip) : void
      {
         if(clip == null)
         {
            return;
         }
         poolFor(level, name).push(clip);
      }

      private static function poolFor(level:int, name:String) : Array
      {
         var byLevel:Object = pools[level];
         if(byLevel == null)
         {
            byLevel = {};
            pools[level] = byLevel;
         }
         var pool:Array = byLevel[name];
         if(pool == null)
         {
            pool = [];
            byLevel[name] = pool;
         }
         return pool;
      }

      private static function harvest(level:int) : void
      {
         var lv:Level;
         try
         {
            lv = make(level);
         }
         catch(e:Error)
         {
            return;
         }
         var i:int = lv.numChildren - 1;
         while(i >= 0)
         {
            var child:DisplayObject = lv.getChildAt(i);
            var name:String = child.name;
            if(name != null && name.length > 0)
            {
               lv.removeChildAt(i);
               poolFor(level,name).push(child);
            }
            i--;
         }
         try
         {
            lv.cullHandler(null);
         }
         catch(e2:Error)
         {
         }
         // Levels that start anything on their own -- level 11's train horn is
         // a ten second timer -- only stop it when they leave the stage, which
         // a level stood up for its art never does.  Tell it that it has.
         try
         {
            lv.dispatchEvent(new Event(Event.REMOVED_FROM_STAGE));
         }
         catch(e3:Error)
         {
         }
      }

      private static function make(level:int) : Level
      {
         switch(level)
         {
            case 1:
               return new Level_1();
            case 2:
               return new Level_2();
            case 3:
               return new Level_3();
            case 4:
               return new Level_4();
            case 5:
               return new Level_5();
            case 6:
               return new Level_6();
            case 7:
               return new Level_7();
            case 8:
               return new Level_8();
            case 9:
               return new Level_9();
            case 10:
               return new Level_10();
            case 11:
               return new Level_11();
            case 12:
               return new Level_12();
            case 13:
               return new Level_13();
            case 14:
               return new Level_14();
            case 15:
               return new Level_15();
            case 16:
               return new Level_16();
            case 17:
               return new Level_17();
         }
         return null as Level;
      }
   }
}
