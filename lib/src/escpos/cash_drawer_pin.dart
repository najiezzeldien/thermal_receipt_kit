/// RJ11/RJ12 cash drawer solenoid kick-out pin selection (`ESC p`).
enum CashDrawerPin {
  /// Do not trigger a cash drawer pulse.
  none,

  /// Pulse connector Pin 2 (`m = 0x00`).
  pin2,

  /// Pulse connector Pin 5 (`m = 0x01`).
  pin5,
}
