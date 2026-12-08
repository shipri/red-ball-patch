package
{
   /**
    * Settings for the Discord presence, in one place so they are easy to
    * change without reading the RPC code.
    *
    * To get a presence shown, register an application at
    * https://discord.com/developers/applications and put its Application ID
    * in `applicationId` below (or pass it at runtime as the flashvar
    * `discord_id`, which is what an embed would do).  Add the RPC origin
    * `http://localhost` to that application's settings as well: the desktop
    * client refuses a socket from an origin the app has not registered.
    * Left as "0", no presence is attempted and the game plays exactly as it
    * does without this.
    */
   public class ClientConfig
   {
      public static const applicationId:String = "1579785292880158793";

      public static const rpcOrigin:String = "http://localhost";
   }
}
