package
{
   import flash.net.SharedObject;

   /**
    * The player's name, and the one place it is kept.
    *
    * A name is what a leaderboard row is, so it is asked for once and
    * remembered: on the menu, NAME sets it, and every run submitted after that
    * carries it.  Nothing else about the player is stored.
    */
   public class Profile
   {
      public static const MAX:int = 16;
      public static const SO_NAME:String = "RedBallProfile";

      private static var so:SharedObject;
      private static var name:String = "";
      private static var tokenValue:String = "";
      private static var filed:String = "";
      private static var loaded:Boolean = false;

      public static function getName() : String
      {
         load();
         return name;
      }

      public static function hasName() : Boolean
      {
         return getName().length > 0;
      }

      /** Trims a typed name into one the board accepts; "" is not a name. */
      public static function clean(param1:String) : String
      {
         if(param1 == null)
         {
            return "";
         }
         var s:String = "";
         var i:int = 0;
         while(i < param1.length)
         {
            var c:String = param1.charAt(i);
            if(c >= "a" && c <= "z" || c >= "A" && c <= "Z" || c >= "0" && c <= "9" || c == " " || c == "_" || c == "-" || c == ".")
            {
               s += c;
            }
            i++;
         }
         while(s.length > 0 && s.charAt(0) == " ")
         {
            s = s.substr(1);
         }
         while(s.length > 0 && s.charAt(s.length - 1) == " ")
         {
            s = s.substr(0,s.length - 1);
         }
         if(s.length > MAX)
         {
            s = s.substr(0,MAX);
         }
         if(s.length == 0)
         {
            return "";
         }
         var first:String = s.charAt(0);
         if(first == " " || first == "_" || first == "-" || first == ".")
         {
            return "";
         }
         return s;
      }

      /**
       * Who this copy of the game is, for the board: a random string made once
       * and kept.  It is what makes a name *yours* -- the first token to send
       * a name owns it, and anyone else with that name is filed as name_2.
       */
      public static function token() : String
      {
         load();
         if(tokenValue.length >= 8)
         {
            return tokenValue;
         }
         var made:String = "";
         var i:int = 0;
         while(i < 20)
         {
            made += int(Math.random() * 36).toString(36);
            i++;
         }
         tokenValue = made;
         var store:SharedObject = shared();
         if(store != null)
         {
            try
            {
               store.data.token = tokenValue;
               store.flush();
            }
            catch(e:Error)
            {
            }
         }
         return tokenValue;
      }

      /**
       * The name the board filed us under: the one we asked for, unless it was
       * somebody else's, in which case the board made one up (name_2).
       */
      public static function filedName() : String
      {
         load();
         return filed.length > 0 ? filed : getName();
      }

      public static function setFiledName(param1:String) : void
      {
         if(param1 == null || param1.length == 0)
         {
            return;
         }
         filed = param1;
         var store:SharedObject = shared();
         if(store != null)
         {
            try
            {
               store.data.filed = filed;
               store.flush();
            }
            catch(e:Error)
            {
            }
         }
      }

      /** null when it was kept, otherwise why not. */
      public static function setName(param1:String) : String
      {
         var s:String = clean(param1);
         if(s.length == 0)
         {
            return "a name is letters or digits, then letters, digits, space, _ - or .";
         }
         name = s;
         if(s != filed)
         {
            filed = "";
         }
         var store:SharedObject = shared();
         if(store != null)
         {
            try
            {
               store.data.name = name;
               store.flush();
            }
            catch(e:Error)
            {
            }
         }
         return null;
      }

      private static function load() : void
      {
         if(loaded)
         {
            return;
         }
         loaded = true;
         var store:SharedObject = shared();
         if(store == null)
         {
            return;
         }
         try
         {
            var saved:* = store.data.name;
            if(saved is String)
            {
               name = clean(saved as String);
            }
            var who:* = store.data.token;
            if(who is String)
            {
               tokenValue = String(who);
            }
            var went:* = store.data.filed;
            if(went is String)
            {
               filed = String(went);
            }
         }
         catch(e:Error)
         {
         }
      }

      private static function shared() : SharedObject
      {
         if(so == null)
         {
            try
            {
               so = SharedObject.getLocal(SO_NAME,"/");
            }
            catch(e:Error)
            {
               so = null;
            }
         }
         return so;
      }
   }
}
