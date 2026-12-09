' Opens Red Ball in Internet Explorer itself, the way the game used to be
' played: IE's own process, with its Flash control.
'
' Windows 11 does not let you start Internet Explorer by double-clicking it
' any more -- it hands you Edge instead, and Edge has no Flash, which is a
' blank window with no loading bar.  Starting it through COM still works,
' because that is what IE mode and other legacy software use.

Option Explicit

Dim fso, here, swf, url, fl, ie

Set fso = CreateObject("Scripting.FileSystemObject")
here = fso.GetParentFolderName(WScript.ScriptFullName)

swf = FindSwf(here)
If swf = "" Then
   MsgBox "The game is not next to this file." & vbCrLf & vbCrLf & _
          "Put ""Red Ball - Tournament Edition.swf"" in the same folder as " & _
          "this .vbs (or in a ""release"" folder beside it) and run it again." & _
          vbCrLf & vbCrLf & "Looked in:" & vbCrLf & here & vbCrLf & here & "\release", _
          48, "Red Ball"
   WScript.Quit 1
End If

Set fl = Nothing
On Error Resume Next
Set fl = CreateObject("ShockwaveFlash.ShockwaveFlash")
If Err.Number <> 0 Or fl Is Nothing Then
   Err.Clear
   MsgBox "There is no Flash Player on this computer." & vbCrLf & vbCrLf & _
          "The game needs the Flash ActiveX control.  Install Flash Player 32 " & _
          "for Internet Explorer (or the Flash content debugger), then run this " & _
          "file again." & vbCrLf & vbCrLf & _
          "A standalone Flash projector or the Ruffle emulator can also open " & _
          "the .swf if Flash cannot be installed.", 48, "Red Ball"
   WScript.Quit 1
End If
Err.Clear
On Error GoTo 0

url = "file:///" & Replace(Replace(swf, "\", "/"), " ", "%20")

Set ie = Nothing
On Error Resume Next
Set ie = CreateObject("InternetExplorer.Application")
If Err.Number <> 0 Or ie Is Nothing Then
   Err.Clear
   MsgBox "Windows will not start Internet Explorer on this computer." & vbCrLf & vbCrLf & _
          "That is what the ""IE11 is not supported"" message means: IE has been " & _
          "disabled, and double-clicking the .swf now lands in Edge, which has " & _
          "no Flash -- a blank window." & vbCrLf & vbCrLf & _
          "Use ""Play Red Ball.cmd"" instead: it runs the game in the Windows " & _
          "HTML Application Host, which uses the same Flash control without " & _
          "starting IE.", 48, "Red Ball"
   WScript.Quit 1
End If
On Error GoTo 0

' The window dressing is optional: if this IE build refuses any of it, the
' game still has to open.
On Error Resume Next
ie.Visible = True
ie.ToolBar = 0
ie.StatusBar = False
ie.MenuBar = False
ie.Resizable = True
ie.Width = 578
ie.Height = 480
ie.Left = 80
ie.Top = 60
Err.Clear
On Error GoTo 0

ie.Navigate2 url

' No message box: the game should simply be there.

' ---------------------------------------------------------------- helpers

Function FindSwf(where)
   Dim dirs, names, i, j, p, any
   dirs = Array(where, where & "\release", _
                fso.GetParentFolderName(where), _
                fso.GetParentFolderName(where) & "\release")
   names = Array("Red Ball - Tournament Edition.swf")

   For i = 0 To UBound(dirs)
      For j = 0 To UBound(names)
         p = dirs(i) & "\" & names(j)
         If fso.FileExists(p) Then
            FindSwf = p
            Exit Function
         End If
      Next
   Next

   For i = 0 To UBound(dirs)
      any = AnySwf(dirs(i))
      If any <> "" Then
         FindSwf = any
         Exit Function
      End If
   Next

   FindSwf = ""
End Function

Function AnySwf(folderPath)
   Dim dir, f, best, spare
   best = ""
   spare = ""
   On Error Resume Next
   Set dir = fso.GetFolder(folderPath)
   If Err.Number = 0 Then
      For Each f In dir.Files
         If LCase(Right(f.Name, 4)) = ".swf" Then
            If InStr(LCase(f.Name), "known good") > 0 Then
               If spare = "" Then spare = f.Path
            Else
               If best = "" Then best = f.Path
            End If
         End If
      Next
   End If
   Err.Clear
   On Error GoTo 0
   If best <> "" Then
      AnySwf = best
   Else
      AnySwf = spare
   End If
End Function
