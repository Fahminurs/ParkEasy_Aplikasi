import 'package:flutter/material.dart';

/// Digunakan agar layar bisa tahu kapan route di atasnya di-pop (mis. kembali dari tab lain).
final RouteObserver<ModalRoute<void>> parkEasyRouteObserver =
    RouteObserver<ModalRoute<void>>();
