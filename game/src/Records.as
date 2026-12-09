package
{
   import flash.net.SharedObject;

   /**
    * Your own best time on each level, kept on this machine.
    *
    * A run is finished before anything is sent anywhere: the game compares it
    * with the best time it already has for that level's code and says so at the
    * bottom of the screen.  Only a run that beats the local best is filed, so
    * the board never fills with worse attempts, and a player with no network
    * still gets a personal best out of the game.
    */
   public class Records
   {
      private static const SO_NAME:String = "RedBallRecords";

      private static var so:SharedObject;
      private static var loaded:Boolean = false;

      /** The best time in milliseconds for a level code, or 0 if never done. */
      public static function best(param1:String) : int
      {
         load();
         if(so == null || param1 == null || param1.length == 0)
         {
            return 0;
         }
         try
         {
            var saved:* = so.data["t_" + param1.toLowerCase()];
            var n:Number = Number(saved);
            if(isNaN(n) || n <= 0)
            {
               return 0;
            }
            return int(n);
         }
         catch(e:Error)
         {
            return 0;
         }
      }

      /**
       * The best of several keys for one level.
       *
       * A level has more than one name to its time: the ID it was published
       * as, the number it is kept under on this machine, and the text of its
       * map.  A kept level's map changes every time it is edited, so the code
       * alone would lose a personal best the moment a block moved; the local
       * number is what stays the same, and the code is still read so times
       * from before that was kept are not thrown away.
       */
      public static function bestOf(param1:Array) : int
      {
         // The local used to be called `best`, the same name as the method it
         // calls.  A local shadows a method of that name, so `best(...)` was a
         // call on an int -- Error #1006, "value is not a function" -- and every
         // row of the levels list went down with it.  The local is `lowest`
         // now, and the call names its class so nothing can shadow it again.
         var lowest:int = 0;
         if(param1 == null)
         {
            return 0;
         }
         var i:int = 0;
         while(i < param1.length)
         {
            var t:int = Records.best(param1[i] == null ? "" : String(param1[i]));
            if(t > 0 && (lowest == 0 || t < lowest))
            {
               lowest = t;
            }
            i++;
         }
         return lowest;
      }

      /** The keys a kept level's runs can sit under. */
      public static function keysOf(param1:Object) : Array
      {
         var keys:Array = [];
         if(param1 == null)
         {
            return keys;
         }
         var pub:String = param1.pub == null ? "" : String(param1.pub);
         if(pub.length > 0)
         {
            keys.push(pub);
         }
         var id:String = param1.id == null ? "" : String(param1.id);
         if(id.length > 0)
         {
            keys.push("lv:" + id.toLowerCase());
         }
         if(param1.code != null)
         {
            keys.push(String(param1.code));
         }
         return keys;
      }

      /** A kept level's best time, whichever of its keys it was filed under. */
      public static function bestLevel(param1:Object) : int
      {
         return bestOf(keysOf(param1));
      }

      public static function has(param1:String) : Boolean
      {
         return best(param1) > 0;
      }

      /** Keeps a time if it beats what was there.  True when it did. */
      public static function offer(param1:String, param2:int) : Boolean
      {
         if(param1 == null || param1.length == 0 || param2 <= 0)
         {
            return false;
         }
         var now:int = best(param1);
         if(now > 0 && param2 >= now)
         {
            return false;
         }
         load();
         if(so == null)
         {
            return true;
         }
         try
         {
            so.data["t_" + param1.toLowerCase()] = param2;
            so.flush();
         }
         catch(e:Error)
         {
         }
         return true;
      }

      /** Forget a level's time -- used when a player wipes their runs. */
      public static function clear(param1:String) : void
      {
         load();
         if(so == null || param1 == null || param1.length == 0)
         {
            return;
         }
         try
         {
            delete so.data["t_" + param1.toLowerCase()];
            so.flush();
         }
         catch(e:Error)
         {
         }
      }

      private static function load() : void
      {
         if(loaded)
         {
            return;
         }
         loaded = true;
         try
         {
            so = SharedObject.getLocal(SO_NAME,"/");
         }
         catch(e:Error)
         {
            so = null;
         }
      }
   }
}
