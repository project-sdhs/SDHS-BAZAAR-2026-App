import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../../../state/booth_live_state.dart';

mixin BoothLiveConsumer<T extends StatefulWidget> on State<T> {
  BoothLiveState? live;
  int _seenRevision = -1;
  void onLiveUpdate(bool refresh);
  void _changed() {
    if (!mounted || live == null) return;
    final refresh = _seenRevision != live!.revision;
    _seenRevision = live!.revision;
    onLiveUpdate(refresh);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = Provider.of<BoothLiveState?>(context);
    if (!identical(next, live)) {
      final replacing = live != null;
      live?.removeListener(_changed);
      live = next;
      _seenRevision = next?.revision ?? -1;
      live?.addListener(_changed);
      onLiveUpdate(replacing);
    }
  }

  @override
  void dispose() {
    live?.removeListener(_changed);
    super.dispose();
  }
}
