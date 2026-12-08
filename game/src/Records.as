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
