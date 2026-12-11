package
{
   /**
    * Levels as things with an ID, the way a game like this shares them.
    *
    * A level is still its code -- the long text is the whole level -- but a
    * code is not something to type into a chat, so publishing it puts the code
    * behind a short ID the worker hands out.  Anyone who has the ID can ask
    * for the level, play it, and see its board; the board of a published level
    * is filed under that ID, so everybody's runs land in the same place.
    */
   public class Published
   {
      /**
       * The ID of the level being played, when it came from the worker; empty
       * when it is the level in the editor.  Runs and boards key off this.
       */
      public static var playingId:String = "";

      /**
       * The number a kept level is filed under on this machine, when one is
       * being played.  Its map code changes whenever it is edited, so the
       * number is what a personal best is kept against.
       */
      public static var playingLocalId:String = "";

      /** The name and maker of the level being played, for the screens. */
      public static var playingName:String = "";
      public static var playingMaker:String = "";

      /** The key a kept level's own best time sits under, or empty. */
      public static function localRecordKey() : String
      {
         if(playingLocalId == null || playingLocalId.length == 0)
         {
            return "";
         }
         return "lv:" + playingLocalId.toLowerCase();
      }

      /** Where a run on what is being played belongs: the ID, or its code. */
      public static function levelKey() : String
      {
         if(playingId != null && playingId.length > 0)
         {
            return playingId.toLowerCase();
         }
         return EditorState.toCode().toLowerCase();
      }

      /** Claim an ID for a level: `code` is the level, `name` what to call it. */
      public static function publish(param1:String, param2:String, param3:Function) : void
      {
         var body:Object = {
            "code":param1,
            "name":param2,
            "creator":Profile.getName(),
            "token":Profile.token(),
            "client":Board.CLIENT
         };
         Board.send2("/publish",Json.stringify(body),param3);
      }

      /**
       * Change a level this player published: the new code replaces the old
       * one and every run filed on it is deleted, because they were made on a
       * map that no longer exists.
       */
      public static function update(param1:String, param2:String, param3:Function, param4:String = null) : void
      {
         var body:Object = {
            "id":param1,
            "code":param2,
            "name":param4 == null ? "" : param4,
            "token":Profile.token()
         };
         Board.send2("/update",Json.stringify(body),param3);
      }

      /** The levels this copy of the game published: (ok, { levels }) */
      public static function mine(param1:Function) : void
      {
         Board.fetch("/mine?token=" + encodeURIComponent(Profile.token()),param1);
      }

      /** Every published level, newest first, or those matching a search. */
      public static function explore(param1:String, param2:int, param3:int, param4:Function) : void
      {
         var q:String = param1 == null ? "" : param1;
         Board.fetch("/levels?q=" + encodeURIComponent(q) + "&limit=" + param2 + "&offset=" + param3,param4);
      }

      /** Whether what is being played has a board anywhere but this machine. */
      public static function isPublished() : Boolean
      {
         return playingId != null && playingId.length > 0;
      }

      /** Read a level by ID: (ok, { id, name, creator, code }) */
      public static function fetch(param1:String, param2:Function) : void
      {
         var id:String = param1 == null ? "" : param1.toLowerCase().replace(/[^0-9a-z]/g,"");
         if(id.length < 1)
         {
            param2(false,{"error":"type the level's ID"});
            return;
         }
         Board.fetch("/level?id=" + encodeURIComponent(id),param2);
      }

      /** Work out, from a kept level, whether what it holds is published. */
      public static function useLevel(param1:Object) : void
      {
         playingId = "";
         playingName = "";
         playingMaker = "";
         playingLocalId = param1 == null || param1.id == null ? "" : String(param1.id);
         if(param1 == null || param1.pub == null)
         {
            return;
         }
         // once a level has a number, its runs belong to that number: editing
         // it afterwards does not quietly move its board somewhere else
         var id:String = String(param1.pub);
         if(id.length == 0)
         {
            return;
         }
         playingId = id;
         playingName = String(param1.name);
         playingMaker = Profile.getName();
      }

      /** Forget which published level was being played. */
      public static function none() : void
      {
         playingId = "";
         playingName = "";
         playingMaker = "";
      }
   }
}
