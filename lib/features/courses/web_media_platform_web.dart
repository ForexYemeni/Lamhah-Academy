// Web implementation of the Lamhah media surfaces (Flutter Web only).
//
// YouTube: an IFrameElement whose srcdoc page loads the official YouTube
// IFrame Player API with controls hidden. The page posts player state to the
// parent window once per second and accepts commands (play/pause/seek) via
// postMessage — no same-origin assumptions, works on any hosting origin.
//
// PDF: an IFrameElement pointing at the (signed) PDF URL; the browser's own
// PDF renderer draws it, fully in-app, no external viewer service involved.
import 'dart:async';
import 'dart:convert';
import 'dart:html' as html;
import 'dart:ui_web' as ui_web;

import 'web_media_platform.dart';

final Map<String, html.IFrameElement> _ytFrames = <String, html.IFrameElement>{};
final Map<String, html.IFrameElement> _pdfFrames = <String, html.IFrameElement>{};
final Map<String, void Function(int, int, int)> _ytCallbacks =
    <String, void Function(int, int, int)>{};
StreamSubscription<html.MessageEvent>? _msgSub;

void _ensureMessageListener() {
  _msgSub ??= html.window.onMessage.listen((html.MessageEvent e) {
    final d = e.data;
    if (d is! String || !d.contains('"lamhaYt":true')) return;
    try {
      final m = jsonDecode(d) as Map<String, dynamic>;
      final vt = m['vt']?.toString();
      final cb = vt != null ? _ytCallbacks[vt] : null;
      if (cb != null) {
        cb((m['t'] as num?)?.toInt() ?? 0, (m['d'] as num?)?.toInt() ?? 0,
            (m['s'] as num?)?.toInt() ?? -1);
      }
    } catch (_) {}
  });
}

String _buildYtHtml(String videoId, String viewId, String origin, int resumeAt) {
  return '<!DOCTYPE html><html><head>'
      '<meta name="viewport" content="width=device-width,initial-scale=1">'
      '<style>*{margin:0;padding:0;border:0;overflow:hidden}'
      'html,body{width:100%;height:100%;background:#000}'
      'iframe{border:0;width:100%;height:100%;pointer-events:none!important}'
      '#player{position:absolute;top:0;left:0;width:100%;height:100%;pointer-events:none!important}</style>'
      '</head><body><div id="player"></div>'
      '<script src="https://www.youtube.com/iframe_api"></script>'
      '<script>'
      'var p;var ytDur=0;var ytTimer=null;var vt="$viewId";'
      'function startPoll(){if(!ytTimer)ytTimer=setInterval(postState,1000);}'
      'function onYouTubeIframeAPIReady(){'
      'var pv={autoplay:0,rel:0,modestbranding:1,controls:0,fs:0,'
      'iv_load_policy:3,cc_load_policy:0,playsinline:1,disablekb:1,'
      'color:"white",enablejsapi:1,widget_referrer:"$origin"};'
      'if($resumeAt>0){pv.start=$resumeAt;}'
      'if(window.location&&window.location.origin&&window.location.origin!=="null"){'
      'pv.origin=window.location.origin;}'
      'p=new YT.Player("player",{videoId:"$videoId",'
      'playerVars:pv,'
      'events:{onReady:function(e){postState();startPoll();},'
      'onStateChange:function(e){postState();startPoll();}}});}'
      'window.addEventListener("unload",function(){if(ytTimer){clearInterval(ytTimer);ytTimer=null;}});'
      'function postState(){'
      'try{if(!p||!p.getCurrentTime)return;'
      'var t=Math.floor(p.getCurrentTime()||0);'
      'var d=Math.floor(p.getDuration()||0);if(d>0)ytDur=d;'
      'var s=p.getPlayerState?p.getPlayerState():-1;'
      'window.parent.postMessage(JSON.stringify({lamhaYt:true,vt:vt,t:t,'
      'd:Math.max(ytDur,d),s:s}),"*");}catch(e){}}'
      'window.addEventListener("message",function(ev){'
      'try{var m=JSON.parse(ev.data);if(m&&m.lamhaCmd){'
      'if(m.cmd==="play"&&p&&p.playVideo)p.playVideo();'
      'if(m.cmd==="pause"&&p&&p.pauseVideo)p.pauseVideo();'
      'if(m.cmd==="seek"&&p&&p.seekTo)p.seekTo(m.sec||0,true);'
      '}}catch(e){}});'
      '</script></body></html>';
}

WebMediaHandle registerYoutubePlayer({
  required String videoId,
  required void Function(int positionSec, int durationSec, int playerState)
      onState,
  int resumeAt = 0,
}) {
  _ensureMessageListener();
  final id =
      'lamha-yt-${DateTime.now().microsecondsSinceEpoch}-$videoId';
  final origin = Uri.base.origin;
  final el = html.IFrameElement()
    ..srcdoc = _buildYtHtml(videoId, id, origin, resumeAt)
    ..style.border = 'none'
    ..style.width = '100%'
    ..style.height = '100%'
    ..style.backgroundColor = '#000'
    ..style.pointerEvents = 'none'
    ..allow = 'autoplay; fullscreen; encrypted-media; picture-in-picture'
    ..setAttribute('allowfullscreen', '');
  _ytFrames[id] = el;
  _ytCallbacks[id] = onState;
  ui_web.platformViewRegistry.registerViewFactory(id, (int v) => el);
  return WebMediaHandle(id);
}

void _sendCmd(WebMediaHandle? handle, Map<String, dynamic> cmd) {
  if (handle == null) return;
  final el = _ytFrames[handle.viewType];
  if (el == null) return;
  try {
    el.contentWindow?.postMessage(
        jsonEncode({'lamhaCmd': true, ...cmd}), '*');
  } catch (_) {}
}

void ytPlay(WebMediaHandle? handle) => _sendCmd(handle, {'cmd': 'play'});
void ytPause(WebMediaHandle? handle) => _sendCmd(handle, {'cmd': 'pause'});
void ytSeekTo(WebMediaHandle? handle, int seconds) =>
    _sendCmd(handle, {'cmd': 'seek', 'sec': seconds});

void disposeYoutubePlayer(WebMediaHandle? handle) {
  if (handle == null) return;
  _ytCallbacks.remove(handle.viewType);
  _ytFrames.remove(handle.viewType)?.remove();
}

WebMediaHandle registerPdfViewer({required String url}) {
  final id = 'lamha-pdf-${DateTime.now().microsecondsSinceEpoch}';
  final viewerSrc = 'pdf_viewer.html?src=${Uri.encodeComponent(url)}';
  final el = html.IFrameElement()
    ..src = viewerSrc
    ..style.border = 'none'
    ..style.width = '100%'
    ..style.height = '100%'
    ..style.backgroundColor = '#1c2333'
    ..allow = 'fullscreen; autoplay; clipboard-read; clipboard-write'
    ..setAttribute('allowfullscreen', '');
  _pdfFrames[id] = el;
  ui_web.platformViewRegistry.registerViewFactory(id, (int v) => el);
  return WebMediaHandle(id);
}

void disposePdfViewer(WebMediaHandle? handle) {
  if (handle == null) return;
  _pdfFrames.remove(handle.viewType)?.remove();
}
