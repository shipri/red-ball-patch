package
{
   import flash.display.DisplayObject;
   import flash.display.DisplayObjectContainer;
   import flash.utils.getTimer;
   import flash.display.MovieClip;
   import flash.events.Event;
   import flash.geom.Rectangle;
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

      /** Where a level can be stood up for a moment, set by `Preloader`. */
      public static var holder:DisplayObjectContainer = null;

      /** Levels waiting on the stage before their art is read. */
      private static var staged:Object = {};

      /** When each of them was stood up, so it is not read too soon. */
      private static var stagedAt:Object = {};

      /** How many times a level has been asked to draw, before giving up. */
      private static var tries:Object = {};

      /** How long a level must have been on the stage before its art exists. */
      private static var WARM_MS:int = 120;

      public static function take(level:int, name:String) : MovieClip
      {
         var pool:Array = poolFor(level, name);
         if(pool.length > 0)
         {
            return pool.pop() as MovieClip;
         }
         if(holder == null)
         {
            // A player that builds a symbol's timeline eagerly -- Flash -- can
            // be harvested the moment the level exists.
            pool = collect(level, name);
         }
         else
         {
            // Ruffle builds a symbol's timeline over a frame, not in the tick
            // it is constructed: a level made and taken apart in one go has
            // children with no art in them, which reads as "that block has no
            // picture" for every block in the game.  So the level is stood up
            // on the stage first and read once it has had frames to build.
            if(staged[level] == null)
            {
               stage(level);
               return null;
            }
            if(!warm(level))
            {
               return null;
            }
            pool = collect(level, name);
            if(pool.length == 0)
            {
               // its art may still be a frame behind: stand it up once more
               stage(level);
            }
         }
         if(pool.length == 0)
         {
            return null;
         }
         return pool.pop() as MovieClip;
      }

      /** Put down every level still standing: the read is over. */
      public static function clearStaged() : void
      {
         for(var key:String in staged)
         {
            var lv:Level = staged[key] as Level;
            staged[key] = null;
            try
            {
               if(lv != null && lv.parent != null)
               {
                  lv.parent.removeChild(lv);
               }
            }
            catch(e:Error)
            {
            }
         }
         staged = {};
         stagedAt = {};
      }

      /** A one-line account of what every level handed over, for `rbDiag`. */
      public static function status() : String
      {
         var out:String = "";
         var l:int = 1;
         while(l <= 17)
         {
            var pieces:int = 0;
            var byLevel:Object = pools[l];
            if(byLevel != null)
            {
               for(var key:String in byLevel)
               {
                  pieces += (byLevel[key] as Array).length;
               }
            }
            out += l + (staged[l] != null ? "*" : "") + ":" + pieces + " ";
            l++;
         }
         return out;
      }

      /** Whether this level is standing on the stage right now. */
      public static function standing(level:int) : Boolean
      {
         return staged[level] != null;
      }

      /** Stand a level up now, so a later ask has something to read. */
      public static function stand(level:int) : void
      {
         if(holder != null && staged[level] == null)
         {
            stage(level);
         }
      }

      /** Whether a staged level has been on the stage long enough to have art. */
      private static function warm(level:int) : Boolean
      {
         if(staged[level] == null)
         {
            return false;
         }
         var since:int = int(stagedAt[level] == null ? 0 : stagedAt[level]);
         return getTimer() - since >= WARM_MS;
      }

      /** Empty one level into the pools, then hand back its pool for `name`. */
      private static function collect(level:int, name:String) : Array
      {
         harvest(level);
         if(name.charAt(name.length - 1) == "*")
         {
            gather(level, name.substring(0, name.length - 1));
         }
         return poolFor(level, name);
      }

      /** Stand a level up off to the side, for its art to exist one frame later. */
      private static function stage(level:int) : void
      {
         try
         {
            var lv:Level = make(level);
            if(lv == null)
            {
               return;
            }
            // On the stage and in the way, not tucked off to the side: a
            // player that drops clips it does not draw also drops their
            // first frame, and the first frame is where the art is placed.
            // The reading happens behind the page's loading screen.
            lv.x = 0;
            lv.y = 0;
            staged[level] = lv;
            stagedAt[level] = getTimer();
            holder.addChild(lv);
            try
            {
               lv.gotoAndStop(1);
            }
            catch(seek:Error)
            {
            }
            Diag.note("art: level " + level + " stood up");
         }
         catch(e:Error)
         {
            Diag.fail("art/stage " + level,e);
         }
      }

      /** Whether a level has been stood up and is waiting to be read. */
      public static function waiting(level:int) : Boolean
      {
         return staged[level] != null;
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
         var lv:Level = staged[level] as Level;
         var wasStaged:Boolean = lv != null;
         if(!wasStaged)
         {
            try
            {
               lv = make(level);
            }
            catch(e:Error)
            {
               return;
            }
         }
         if(lv == null)
         {
            return;
         }
         if(wasStaged)
         {
            // Only a level that has actually drawn something is worth taking
            // apart.  A player that builds a symbol's timeline over a frame
            // will hand over children with nothing in them, and a pool of
            // those is a palette of empty pictures.
            var area:Rectangle = null;
            try
            {
               area = lv.getBounds(lv);
            }
            catch(measure:Error)
            {
               area = null;
            }
            if(area == null || area.width < 2 || area.height < 2)
            {
               Diag.note("art: level " + level + " still empty (" +
                  (area == null ? "no bounds" : Math.round(area.width) + "x" + Math.round(area.height)) +
                  ", " + lv.numChildren + " children)");
               stagedAt[level] = getTimer();
               var nth:int = int(tries[level] == null ? 0 : tries[level]) + 1;
               tries[level] = nth;
               // ask it to run a frame: a queue of tags is only applied when
               // the clip's own frame is processed.  Failing that, take it off
               // the stage and put it back, which starts its first frame over.
               try
               {
                  if(nth % 3 == 0 && lv.parent != null)
                  {
                     lv.parent.removeChild(lv);
                     holder.addChild(lv);
                  }
                  else
                  {
                     lv.play();
                     lv.nextFrame();
                     lv.stop();
                  }
               }
               catch(seek:Error)
               {
               }
               return;
            }
            staged[level] = null;
            try
            {
               if(lv.parent != null)
               {
                  lv.parent.removeChild(lv);
               }
            }
            catch(left:Error)
            {
            }
         }
         var i:int = lv.numChildren - 1;
         Diag.note("art: level " + level + " gave " + lv.numChildren + " pieces");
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
         if(poolFor(level, "levelNil").length >= 0 && lv.numChildren > 0)
         {
            // a level stood up on the stage keeps its un-named children: they
            // are of no use as blocks, but they must not stay attached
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
