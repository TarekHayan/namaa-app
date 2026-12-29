abstract final class NamaaSpace {
  static const double s1 = 4;
  static const double s2 = 8;
  static const double s3 = 16;
  static const double s4 = 24;
  static const double s5 = 40;
  static const double s6 = 64;
}

abstract final class NamaaRadius {
  /// Small elements.
  static const double sm = 16;

  /// Cards, buttons, fields and most elements.
  static const double md = 28;

  /// Windows.
  static const double lg = 40;

  /// Rows inside a menu, and the tiles of the add panel.
  static const double row = 20;

  /// The name that shows beside an icon.
  static const double tip = 8;

  static const double mobileCheck = 8;
  static const double desktopCheck = 6;
}

abstract final class NamaaIconSize {
  static const double xs = 16;
  static const double sm = 20;
  static const double md = 24;

  /// Tiles of the mobile design.
  static const double tile = 28;
  static const double lg = 32;
}

abstract final class NamaaLine {
  /// Edges and dividers.
  static const double border = 1;

  /// The edge of a field that is active or has an error.
  static const double active = 2;

  /// The keyboard ring, and its distance from the element.
  static const double focus = 2;
}

/// How far an element shrinks while it is pressed.
abstract final class NamaaPress {
  static const double normal = 0.97;

  /// Wide elements of the mobile design.
  static const double wide = 0.985;

  /// Check boxes, radio circles and calendar days.
  static const double small = 0.88;
}

/// Sizes of the mobile design.
abstract final class NamaaMobile {
  static const double touch = 48;
  static const double button = 56;
  static const double buttonSmall = 40;
  static const double field = 56;
  static const double switchWidth = 56;
  static const double switchHeight = 32;
  static const double switchThumb = 24;
  static const double switchThumbPressed = 28;
  static const double check = 24;
  static const double radioDot = 12;
  static const double tile = 88;
  static const double day = 40;
  static const double dayCell = 48;
  static const double wheelRow = 48;
  static const double sheetGap = 8;
  static const double sheetRise = 20;
  static const double sheetHandle = 40;
  static const double sheetHandleDragged = 56;
  static const double sheetHandleHeight = 4;
  static const double sheetFall = 16;
  static const double sheetMaxWidth = 430;

  /// Between a full sheet and the edges of the screen, both together.
  static const double sheetMaxGap = 32;

  /// A floating panel closes when it is dragged past this.
  static const double dragToClose = 80;
  static const double listRow = 64;
  static const double rowCircle = 40;
  static const double card = 104;
  static const double swipeAction = 72;
  static const double tag = 28;
  static const double ring = 120;
  static const double ringSmall = 48;
  static const double topBar = 56;
  static const double round = 48;
  static const double dock = 64;
  static const double dockBottom = 24;

  /// Above the three-button bar of Android.
  static const double dockBottomButtons = 56;

  /// Empty space at the end of a page, so its last row clears the dock.
  static const double pageEnd = 128;
  static const double tab = 48;
  static const double menuWidth = 264;
  static const double dialogCircle = 56;

  /// A picture in a dialog in place of the circle, and the room of a sentence
  /// that changes while the dialog is open.
  static const double dialogPicture = 132;
  static const double dialogLines = 56;
  static const double toast = 56;

  /// A toast leaves when it is swiped down past this.
  static const double toastSwipe = 32;

  /// How much a thing grows while its menu is open.
  static const double lifted = 1.02;

  /// The veil behind the clock shows after this much scrolling.
  static const double veilFrom = 28;
}

/// Sizes of the desktop design.
abstract final class NamaaDesktop {
  static const double button = 36;
  static const double buttonSmall = 28;
  static const double field = 40;
  static const double fieldLabel = 104;
  static const double fieldAction = 32;
  static const double row = 40;
  static const double chip = 40;
  static const double switchWidth = 40;
  static const double switchHeight = 24;
  static const double switchThumb = 16;
  static const double switchThumbPressed = 20;
  static const double check = 20;
  static const double radioDot = 8;
  static const double toggleRow = 36;
  static const double toggleIcon = 18;
  static const double day = 32;
  static const double dayCell = 36;
  static const double month = 252;
  static const double timeWidth = 40;
  static const double timeHeight = 36;
  static const double menuMax = 320;
  static const double listRow = 48;

  /// A row that can be finished.
  static const double taskRow = 52;
  static const double rowCircle = 32;
  static const double card = 120;
  static const double tag = 24;
  static const double ring = 96;
  static const double ringSmall = 40;
  static const double topBar = 56;
  static const double round = 36;
  static const double searchMax = 300;
  static const double sidebar = 232;
  static const double sidebarFolded = 64;
  static const double sidebarRow = 40;
  static const double tab = 32;
  static const double menuWidth = 240;
  static const double menuRow = 36;
  static const double dialog = 400;
  static const double dialogCircle = 48;
  static const double dialogPicture = 124;
  static const double dialogLines = 66;

  /// A dialog with a picture beside its words.
  static const double dialogWide = 420;

  /// The busy mark in the button of that dialog.
  static const double dialogWideIcon = 22;
  static const double toast = 360;
  static const double toastHeight = 48;
  static const double toastButton = 32;

  /// The room the three buttons of a Mac need: they end at 68.
  static const double macButtons = 76;
  static const double windowMinWidth = 880;
  static const double windowMinHeight = 600;

  /// Below this the sidebar folds by itself.
  static const double sidebarFoldsBelow = 1080;

  /// Below this the page margins shrink and the calendar shows one month.
  static const double narrowBelow = 900;
  static const double contentMax = 1120;
  static const double pageSide = 32;

  /// A card beside a list, and the narrowest window that has room for it.
  static const double aside = 420;
  static const double asideFrom = 1000;

  /// The bar turns to glass after this much scrolling.
  static const double titleLifts = 4;
  static const double textMax = 720;
}

/// Sizes that both designs share.
abstract final class NamaaSize {
  static const double rowGap = 4;
  static const double badge = 20;
  static const double badgeDot = 8;
  static const double progress = 8;
  static const double progressThin = 4;
  static const double emptyCircle = 80;
  static const double emptyHeight = 340;
  static const double emptyText = 300;
}
