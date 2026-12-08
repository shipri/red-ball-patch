package
{
   import flash.display.Bitmap;
   import flash.display.BitmapData;
   import flash.display.DisplayObject;
   import flash.display.MovieClip;
   import flash.display.Shape;
   import flash.display.Sprite;
   import flash.events.Event;
   import flash.events.KeyboardEvent;
   import flash.events.MouseEvent;
   import flash.geom.Matrix;
   import flash.geom.Rectangle;
   import flash.text.TextField;
   import flash.text.TextFormat;
   import flash.ui.Keyboard;
   import flash.utils.getDefinitionByName;

   /**
    * The level editor: the palette of the game's own blocks on the left, the
    * level being built on the right.
    *
    * Palette entry 0 is the ball's start, 1 the goal; the rest are the blocks
    * EditorBlocks lists, each drawn from the art of the level it came from.
    *
    * Place with a click, drag with the mouse still down, rotate with R, throw
    * away with a right click.  The arrows pan the level, and the level is
    * whatever the pointer saw of it last time you left -- it is saved after
    * every change.
    */
   public class EditorScreen extends Sprite
   {
      private static const TOP:int = 26;
      private static const PAL_W:int = 150;
      private static const CANVAS_X:int = 150;
      private static const CANVAS_W:int = 400;
      private static const CANVAS_H:int = 374;
      private static const ROW_H:int = 30;
      private static const ROWS:int = 10;
      private static const GRID:int = 10;

      private var preloader:Preloader;
      private var board:Sprite;
      private var grid:Shape;
      private var highlight:Shape;
      private var palette:Sprite;
      private var markerStart:Sprite;
      private var markerGoal:Sprite;
      private var status:TextField;
      private var pageLabel:TextField;
      private var entries:Array;
      private var entriesPage:int = 0;
      private var selected:int = 2;
      private var camX:Number = 0;
      private var camY:Number = 0;
      private var dragging:Object = null;
      private var dragDX:Number = 0;
      private var dragDY:Number = 0;
      private var panning:Boolean = false;
      private var panX:Number = 0;
      private var panY:Number = 0;
      private var hovered:MovieClip = null;
      private var thumbs:Object = {};
      private var selBox:Shape;
      private var pending:int = -1;

      public function EditorScreen(param1:Preloader)
      {
         super();
         this.preloader = param1;
         EditorState.load();
         this.buildEntries();
         this.drawChrome();
         this.buildBoard();
         this.buildPalette();
         this.updateStatus();
         addEventListener(Event.ADDED_TO_STAGE,this.onAdded);
         addEventListener(Event.REMOVED_FROM_STAGE,this.onRemoved);
      }

      // ---- set-up -----------------------------------------------------------

      private function buildEntries() : void
      {
         this.entries = [{"special":"start"},{"special":"goal"}];
         var seen:Object = {};
         var i:int = 0;
         while(i < EditorBlocks.ALL.length)
         {
            var b:Object = EditorBlocks.ALL[i];
            var key:String = b.l + ":" + b.n;
            if(seen[key] == null)
            {
               seen[key] = true;
               this.entries.push({"block":i});
            }
            i++;
         }
      }

      private function drawChrome() : void
      {
         var bg:Shape = new Shape();
         bg.graphics.beginFill(0x161C22);
         bg.graphics.drawRect(0,0,550,400);
         bg.graphics.endFill();
         bg.graphics.beginFill(0x0E1216);
         bg.graphics.drawRect(0,0,550,TOP);
         bg.graphics.beginFill(0x10161B);
         bg.graphics.drawRect(0,TOP,PAL_W,400 - TOP);
         bg.graphics.beginFill(0xD8E0E8);
         bg.graphics.drawRect(CANVAS_X,TOP,CANVAS_W,CANVAS_H);
         bg.graphics.endFill();
         addChild(bg);

         this.label("LEVEL EDITOR",10,5,120,16,0xFFFFFF,12);
         this.button("PLAY",330,4,52,18,0x2E7D32,this.play);
         this.button("SAVE",386,4,52,18,0x37474F,this.save);
         this.button("CLEAR",442,4,52,18,0x8D6E63,this.clearAll);
         this.button("EXIT",498,4,46,18,0x455A64,this.exit);

         this.status = this.label("",CANVAS_X + 6,TOP + 4,CANVAS_W - 12,16,0x8A9BA8,10);
      }

      private function buildBoard() : void
      {
         var frame:Shape = new Shape();
         frame.graphics.lineStyle(1,0x000000);
         frame.graphics.drawRect(CANVAS_X,TOP,CANVAS_W,CANVAS_H);
         addChild(frame);

         this.board = new Sprite();
         this.board.x = CANVAS_X;
         this.board.y = TOP;
         addChild(this.board);

         var maskShape:Shape = new Shape();
         maskShape.graphics.beginFill(0x000000);
         maskShape.graphics.drawRect(CANVAS_X,TOP,CANVAS_W,CANVAS_H);
         maskShape.graphics.endFill();
         addChild(maskShape);
         this.board.mask = maskShape;

         this.grid = new Shape();
         this.board.addChild(this.grid);

         this.markerStart = this.marker(0x29B6F6,"S");
         this.board.addChild(this.markerStart);
         this.markerGoal = this.marker(0x66BB6A,"G");
         this.board.addChild(this.markerGoal);

         this.highlight = new Shape();
         this.highlight.x = CANVAS_X;
         this.highlight.y = TOP;
         this.addChild(this.highlight);

         this.board.mouseEnabled = false;
         this.board.mouseChildren = false;

         // The whole screen hears the mouse; the palette and the toolbar keep their
         // own clicks, and a click outside the level is ignored by onCanvasDown.
         addEventListener(MouseEvent.MOUSE_DOWN,this.onCanvasDown);

         this.markerStart.x = EditorState.startX;
         this.markerStart.y = EditorState.startY;
         this.markerGoal.x = EditorState.goalX;
         this.markerGoal.y = EditorState.goalY;

         this.drawPlaced();
         this.updateCamera();
      }

      private function buildPalette() : void
      {
         this.palette = new Sprite();
         addChild(this.palette);
         this.button("<",4,376,18,18,0x263238,this.prevPage);
         this.button(">",PAL_W - 22,376,18,18,0x263238,this.nextPage);
         this.pageLabel = this.label("",28,378,90,16,0x8A9BA8,10);
         this.showPage();
      }

      private function showPage() : void
      {
         while(this.palette.numChildren > 0)
         {
            this.palette.removeChildAt(0);
         }
         var pages:int = Math.max(1,Math.ceil(this.entries.length / ROWS));
         if(this.entriesPage >= pages)
         {
            this.entriesPage = pages - 1;
         }
         if(this.entriesPage < 0)
         {
            this.entriesPage = 0;
         }
         var i:int = 0;
         while(i < ROWS)
         {
            var idx:int = this.entriesPage * ROWS + i;
            if(idx >= this.entries.length)
            {
               break;
            }
            this.palette.addChild(this.paletteRow(idx,2 + i * ROW_H));
            i++;
         }
         if(this.selBox == null)
         {
            this.selBox = new Shape();
            this.selBox.graphics.lineStyle(2,0x64B5F6,1);
            this.selBox.graphics.drawRect(2,0,PAL_W - 6,ROW_H - 2);
         }
         this.palette.addChild(this.selBox);
         this.positionSelection();
         this.pageLabel.text = (this.entriesPage + 1) + "/" + pages;
      }

      private function paletteRow(param1:int, param2:Number) : Sprite
      {
         var row:Sprite = new Sprite();
         var e:Object = this.entries[param1];
         var bg:Shape = new Shape();
         bg.graphics.beginFill(0x1B232A);
         bg.graphics.drawRect(2,param2,PAL_W - 6,ROW_H - 2);
         bg.graphics.endFill();
         row.addChild(bg);
         var art:DisplayObject = e.special != null ? this.marker(e.special == "start" ? 0x29B6F6 : 0x66BB6A,e.special == "start" ? "S" : "G") : this.thumbnail(int(e.block));
         if(art != null)
         {
            art.x = 6 + (34 - art.width) / 2;
            art.y = param2 + (ROW_H - 2 - art.height) / 2;
            row.addChild(art);
         }
         var b:Object = e.block == null ? null : EditorBlocks.ALL[int(e.block)];
         var name:String = e.special != null ? (e.special == "start" ? "Ball start" : "Goal") : String(b.n);
         var tf:TextField = this.label(name,42,param2 + 8,PAL_W - 48,14,0xE0E6EC,9);
         row.addChild(tf);
         row.buttonMode = true;
         row.name = String(param1);
         row.addEventListener(MouseEvent.CLICK,this.onRowClick);
         return row;
      }

      private function onRowClick(param1:MouseEvent) : void
      {
         var row:DisplayObject = param1.currentTarget as DisplayObject;
         if(row == null)
         {
            return;
         }
         this.pending = int(row.name);
      }

      /**
       * Selection is applied on the next frame rather than inside the click:
       * the row it came from is inside the list being restyled.
       */
      private function applyPending(param1:Event) : void
      {
         if(this.pending < 0)
         {
            return;
         }
         if(this.pending < 0)
         {
            return;
         }
         var idx:int = this.pending;
         this.pending = -1;
         this.selected = idx;
         this.positionSelection();
         this.updateStatus();
      }

      /** Slide the box over the block that clicks place. */
      private function positionSelection() : void
      {
         if(this.selBox == null)
         {
            return;
         }
         var i:int = this.selected - this.entriesPage * ROWS;
         this.selBox.visible = i >= 0 && i < ROWS;
         if(this.selBox.visible)
         {
            this.selBox.y = 2 + i * ROW_H;
         }
      }

      private function thumbnail(param1:int) : DisplayObject
      {
         if(this.thumbs[param1] != null)
         {
            return new Bitmap(this.thumbs[param1] as BitmapData);
         }
         var b:Object = EditorBlocks.ALL[param1];
         var clip:MovieClip = ArtFactory.take(int(b.l),String(b.n));
         if(clip == null)
         {
            return null;
         }
         var data:BitmapData;
         try
         {
            var bounds:Rectangle = clip.getBounds(clip);
            if(bounds.width < 1 || bounds.height < 1)
            {
               bounds = new Rectangle(0,0,34,20);
            }
            var scale:Number = Math.min(34 / bounds.width,26 / bounds.height,1);
            data = new BitmapData(Math.max(1,Math.ceil(bounds.width * scale)),Math.max(1,Math.ceil(bounds.height * scale)),true,0);
            var m:Matrix = new Matrix();
            m.scale(scale,scale);
            m.translate(-bounds.x * scale,-bounds.y * scale);
            data.draw(clip,m);
         }
         catch(e:Error)
         {
            data = new BitmapData(20,20,true,0);
         }
         ArtFactory.put(int(b.l),String(b.n),clip);
         this.thumbs[param1] = data;
         return new Bitmap(data);
      }

      // ---- the level being built -------------------------------------------

      private function drawPlaced() : void
      {
         while(this.board.numChildren > 3)
         {
            this.board.removeChildAt(3);
         }
         var i:int = 0;
         while(i < EditorState.layout.length)
         {
            var item:Object = EditorState.layout[i];
            var k:int = int(item.k);
            var def:Object = EditorBlocks.ALL[k];
            var clip:MovieClip = ArtFactory.take(int(def.l),String(def.n));
            if(clip != null)
            {
               clip.x = Number(item.x);
               clip.y = Number(item.y);
               clip.rotation = Number(item.rot);
               this.board.addChildAt(clip,this.board.numChildren);
            }
            i++;
         }
      }

      private function updateCamera() : void
      {
         if(this.board == null)
         {
            return;
         }
         this.board.x = CANVAS_X - this.camX;
         this.board.y = TOP - this.camY;
         this.drawGrid();
         this.markerStart.x = EditorState.startX;
         this.markerStart.y = EditorState.startY;
         this.markerGoal.x = EditorState.goalX;
         this.markerGoal.y = EditorState.goalY;
      }

      private function drawGrid() : void
      {
         if(this.grid == null)
         {
            return;
         }
         this.grid.graphics.clear();
         this.grid.graphics.lineStyle(1,0xBFD4E2,0.5);
         var x:Number = Math.floor(this.camX / 50) * 50;
         while(x < this.camX + CANVAS_W)
         {
            this.grid.graphics.moveTo(x,this.camY);
            this.grid.graphics.lineTo(x,this.camY + CANVAS_H);
            x += 50;
         }
         var y:Number = Math.floor(this.camY / 50) * 50;
         while(y < this.camY + CANVAS_H)
         {
            this.grid.graphics.moveTo(this.camX,y);
            this.grid.graphics.lineTo(this.camX + CANVAS_W,y);
            y += 50;
         }
      }

      private function worldX(param1:Number) : Number
      {
         return Math.round((param1 - CANVAS_X + this.camX) / GRID) * GRID;
      }

      private function worldY(param1:Number) : Number
      {
         return Math.round((param1 - TOP + this.camY) / GRID) * GRID;
      }

      private function clipUnder(param1:Number, param2:Number) : MovieClip
      {
         var i:int = this.board.numChildren - 1;
         while(i >= 3)
         {
            var clip:MovieClip = this.board.getChildAt(i) as MovieClip;
            if(clip != null && clip.hitTestPoint(param1,param2,true))
            {
               return clip;
            }
            i--;
         }
         return null;
      }

      /** 0 for the left button, 2 for the right; players that do not say are left. */
      private function buttonOf(param1:MouseEvent) : int
      {
         try
         {
            return int(param1.buttonIndex);
         }
         catch(e:Error)
         {
            return 0;
         }
      }

      /**
       * A placed clip's layout entry.  The blocks keep the names their levels
       * gave them (a player refuses to rename timeline art), so the position in
       * the board says which one this is: the first three children are the
       * grid and the two markers.
       */
      private function indexOfClip(param1:DisplayObject) : int
      {
         if(param1 == null)
         {
            return -1;
         }
         try
         {
            var i:int = this.board.getChildIndex(param1);
            return i >= 3 ? i - 3 : -1;
         }
         catch(e:Error)
         {
            return -1;
         }
      }

      // ---- events -----------------------------------------------------------

      private function onCanvasDown(param1:MouseEvent) : void
      {
         if(this.mouseX < CANVAS_X || this.mouseX > CANVAS_X + CANVAS_W || this.mouseY < TOP || this.mouseY > TOP + CANVAS_H)
         {
            return;
         }
         var wx:Number = this.worldX(this.mouseX);
         var wy:Number = this.worldY(this.mouseY);
         var under:MovieClip = this.clipUnder(this.mouseX,this.mouseY);
         var idx:int = this.indexOfClip(under);
         if(this.buttonOf(param1) == 2)
         {
            if(idx >= 0)
            {
               EditorState.layout.splice(idx,1);
               this.drawPlaced();
               EditorState.save();
               this.updateStatus();
            }
            else
            {
               this.panning = true;
               this.panX = this.mouseX + this.camX;
               this.panY = this.mouseY + this.camY;
            }
            return;
         }
         var e:Object = this.entries[this.selected];
         if(e.special != null)
         {
            if(e.special == "start")
            {
               EditorState.startX = wx;
               EditorState.startY = wy;
            }
            else
            {
               EditorState.goalX = wx;
               EditorState.goalY = wy;
            }
            this.updateCamera();
            EditorState.save();
            return;
         }
         if(idx >= 0)
         {
            this.dragging = EditorState.layout[idx];
            this.dragDX = under.x - wx;
            this.dragDY = under.y - wy;
            return;
         }
         var item:Object = {"k":int(e.block),"x":wx,"y":wy,"rot":0};
         EditorState.layout.push(item);
         this.drawPlaced();
         this.dragging = item;
         this.dragDX = 0;
         this.dragDY = 0;
         this.updateStatus();
      }

      private function onCanvasUp(param1:MouseEvent) : void
      {
         if(this.panning)
         {
            this.panning = false;
            return;
         }
         if(this.dragging != null)
         {
            this.dragging = null;
            EditorState.save();
         }
      }

      private function onMove(param1:MouseEvent) : void
      {
         if(this.panning)
         {
            this.camX = Math.max(0,this.panX - this.mouseX);
            this.camY = Math.max(0,this.panY - this.mouseY);
            this.updateCamera();
            return;
         }
         if(this.mouseX < CANVAS_X || this.mouseX > CANVAS_X + CANVAS_W || this.mouseY < TOP || this.mouseY > TOP + CANVAS_H)
         {
            this.highlight.graphics.clear();
            return;
         }
         if(this.dragging != null)
         {
            this.dragging.x = this.worldX(this.mouseX) + this.dragDX;
            this.dragging.y = this.worldY(this.mouseY) + this.dragDY;
            var i:int = 0;
            while(i < this.board.numChildren)
            {
               var c:MovieClip = this.board.getChildAt(i) as MovieClip;
               if(c != null && this.indexOfClip(c) >= 0 && EditorState.layout[this.indexOfClip(c)] === this.dragging)
               {
                  c.x = this.dragging.x;
                  c.y = this.dragging.y;
               }
               i++;
            }
            return;
         }
         this.hovered = this.clipUnder(this.mouseX,this.mouseY);
         this.highlight.graphics.clear();
         if(this.hovered != null)
         {
            var b:Rectangle = this.hovered.getBounds(this.board);
            this.highlight.graphics.lineStyle(1,0x1E88E5,1);
            this.highlight.graphics.drawRect(b.x - this.camX,b.y - this.camY,b.width,b.height);
         }
      }

      private function onKey(param1:KeyboardEvent) : void
      {
         var step:Number = 40;
         switch(param1.keyCode)
         {
            case Keyboard.LEFT:
               this.camX = Math.max(0,this.camX - step);
               break;
            case Keyboard.RIGHT:
               this.camX += step;
               break;
            case Keyboard.UP:
               this.camY = Math.max(0,this.camY - step);
               break;
            case Keyboard.DOWN:
               this.camY += step;
               break;
            case 82:
               this.rotateHovered(15);
               break;
            case Keyboard.DELETE:
            case Keyboard.BACKSPACE:
               var idx:int = this.indexOfClip(this.hovered);
               if(idx >= 0)
               {
                  EditorState.layout.splice(idx,1);
                  this.drawPlaced();
                  EditorState.save();
                  this.updateStatus();
               }
               param1.preventDefault();
               break;
            default:
               return;
         }
         this.updateCamera();
      }

      private function rotateHovered(param1:Number) : void
      {
         var idx:int = this.indexOfClip(this.hovered);
         if(idx < 0)
         {
            return;
         }
         EditorState.layout[idx].rot = (Number(EditorState.layout[idx].rot) + param1) % 360;
         this.drawPlaced();
         EditorState.save();
      }

      private function onAdded(param1:Event) : void
      {
         addEventListener(Event.ENTER_FRAME,this.applyPending);
         if(stage != null)
         {
            stage.addEventListener(KeyboardEvent.KEY_DOWN,this.onKey);
            stage.addEventListener(MouseEvent.MOUSE_UP,this.onCanvasUp);
            stage.addEventListener(MouseEvent.MOUSE_MOVE,this.onMove);
            stage.showDefaultContextMenu = false;
         }
      }

      private function onRemoved(param1:Event) : void
      {
         removeEventListener(Event.ENTER_FRAME,this.applyPending);
         if(stage != null)
         {
            stage.removeEventListener(KeyboardEvent.KEY_DOWN,this.onKey);
            stage.removeEventListener(MouseEvent.MOUSE_UP,this.onCanvasUp);
            stage.removeEventListener(MouseEvent.MOUSE_MOVE,this.onMove);
            stage.showDefaultContextMenu = true;
         }
      }

      // ---- buttons ----------------------------------------------------------

      private function play() : void
      {
         EditorState.save();
         if(EditorState.layout.length == 0)
         {
            this.updateStatus("Nothing built yet -- place a block first.");
            return;
         }
         Preloader.startLevelNum = EditorState.LEVEL_ID;
         if(this.parent != null)
         {
            this.parent.removeChild(this);
         }
         this.preloader.gotoAndStop("game");
      }

      private function save() : void
      {
         EditorState.save();
         this.updateStatus();
      }

      private function clearAll() : void
      {
         EditorState.clear();
         this.drawPlaced();
         this.updateCamera();
         this.updateStatus();
      }

      private function exit() : void
      {
         EditorState.save();
         if(this.parent != null)
         {
            this.parent.removeChild(this);
         }
      }

      private function prevPage() : void
      {
         this.entriesPage--;
         this.showPage();
      }

      private function nextPage() : void
      {
         this.entriesPage++;
         this.showPage();
      }

      private function updateStatus(param1:String = null) : void
      {
         if(this.status == null)
         {
            return;
         }
         if(param1 != null)
         {
            this.status.text = param1;
            return;
         }
         var e:Object = this.entries[this.selected];
         var what:String = e.special != null ? (e.special == "start" ? "click: ball start" : "click: goal") : ("click: " + String(EditorBlocks.ALL[int(e.block)].n));
         this.status.text = what + "   blocks: " + EditorState.layout.length + "   R rotate, right click deletes, arrows pan";
      }

      // ---- small stuff ------------------------------------------------------

      private function label(param1:String, param2:Number, param3:Number, param4:Number, param5:Number, param6:uint, param7:int) : TextField
      {
         var fmt:TextFormat = new TextFormat();
         fmt.size = param7;
         fmt.font = "Consolas";
         fmt.color = param6;
         var tf:TextField = new TextField();
         tf.defaultTextFormat = fmt;
         tf.text = param1;
         tf.x = param2;
         tf.y = param3;
         tf.width = param4;
         tf.height = param5;
         tf.selectable = false;
         tf.mouseEnabled = false;
         addChild(tf);
         return tf;
      }

      private function button(param1:String, param2:Number, param3:Number, param4:Number, param5:Number, param6:uint, param7:Function) : Sprite
      {
         var s:Sprite = new Sprite();
         var g:Shape = new Shape();
         g.graphics.beginFill(param6);
         g.graphics.drawRect(0,0,param4,param5);
         g.graphics.endFill();
         s.addChild(g);
         var fmt:TextFormat = new TextFormat();
         fmt.size = 10;
         fmt.font = "Consolas";
         fmt.color = 0xFFFFFF;
         fmt.align = "center";
         var tf:TextField = new TextField();
         tf.defaultTextFormat = fmt;
         tf.text = param1;
         tf.width = param4;
         tf.height = param5;
         tf.y = 3;
         tf.selectable = false;
         tf.mouseEnabled = false;
         s.addChild(tf);
         s.x = param2;
         s.y = param3;
         s.buttonMode = true;
         s.addEventListener(MouseEvent.CLICK,function(e:MouseEvent):void
         {
            param7();
         });
         addChild(s);
         return s;
      }

      private function marker(param1:uint, param2:String) : Sprite
      {
         var s:Sprite = new Sprite();
         var g:Shape = new Shape();
         g.graphics.lineStyle(2,param1);
         g.graphics.drawCircle(0,0,9);
         g.graphics.endFill();
         s.addChild(g);
         var fmt:TextFormat = new TextFormat();
         fmt.size = 9;
         fmt.font = "Consolas";
         fmt.color = param1;
         fmt.align = "center";
         var tf:TextField = new TextField();
         tf.defaultTextFormat = fmt;
         tf.text = param2;
         tf.width = 14;
         tf.height = 12;
         tf.x = -7;
         tf.y = -6;
         tf.selectable = false;
         tf.mouseEnabled = false;
         s.addChild(tf);
         return s;
      }
   }
}
