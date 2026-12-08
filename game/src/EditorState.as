package
{
   import flash.net.SharedObject;

   /**
    * The level the editor is building, and where it is kept.
    *
    * A block is `{k, x, y, rot}`: `k` indexes EditorBlocks.ALL (the block, its
    * shape and its physics), `x`/`y` are its place in the level and `rot` its
    * angle in degrees.  The layout survives a restart in a SharedObject next
    * to the game's own save file.
    */
   public class EditorState
   {
      public static const SLOT:String = "custom";

      /** The id Game.SetLevel builds an editor level from. */
      public static const LEVEL_ID:int = 100;

      public static var layout:Array = [];

      /** Where a new level's ball starts, and the goal, until they are moved. */
      public static var startX:Number = 80;
      public static var startY:Number = 120;
      public static var goalX:Number = 420;
      public static var goalY:Number = 120;

      private static var so:SharedObject;

      public static function store() : SharedObject
      {
         if(so == null)
         {
            try
            {
               so = SharedObject.getLocal("RedBallEditor","/");
            }
            catch(e:Error)
            {
               so = null;
            }
         }
         return so;
      }

      public static function load() : void
      {
         var o:SharedObject = store();
         layout = [];
         startX = 80;
         startY = 120;
         goalX = 420;
         goalY = 120;
         if(o != null && o.data != null && o.data.level is Array)
         {
            layout = o.data.level as Array;
            if(o.data.startX is Number)
            {
               startX = o.data.startX;
               startY = o.data.startY;
               goalX = o.data.goalX;
               goalY = o.data.goalY;
            }
         }
      }

      public static function save() : void
      {
         var o:SharedObject = store();
         if(o == null)
         {
            return;
         }
         o.data.level = layout;
         o.data.startX = startX;
         o.data.startY = startY;
         o.data.goalX = goalX;
         o.data.goalY = goalY;
         try
         {
            o.flush();
         }
         catch(e:Error)
         {
         }
      }

      public static function clear() : void
      {
         layout = [];
         startX = 80;
         startY = 120;
         goalX = 420;
         goalY = 120;
         save();
      }
   }
}
