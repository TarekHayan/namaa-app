// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'device_settings.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$DeviceSettings {

 ThemeMode get theme; AppIconColor get icon; bool get haptics; bool get solidGlass;/// As the user left the side bar in a wide window.
 bool get sidebarFolded;/// The start button of Welcome was pressed. Welcome never shows again on
/// this device, also not after signing out.
 bool get welcomePassed;/// An account was open here once, so the app asks to sign in and no longer
/// to make one. Signing out keeps it. The account tells it to the pages.
 bool get signedInBefore;/// The server signed this device out. Signing in says so until somebody
/// enters, or signs out by themself. The account tells it to the pages.
 bool get endedByServer;/// The language of the account that is open, or the last one that was used
/// here. Null follows the device.
 String? get language;/// The account that opens with the app.
 String? get accountId;
/// Create a copy of DeviceSettings
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DeviceSettingsCopyWith<DeviceSettings> get copyWith => _$DeviceSettingsCopyWithImpl<DeviceSettings>(this as DeviceSettings, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as DeviceSettings;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DeviceSettings&&(identical(other.theme, _this.theme) || other.theme == _this.theme)&&(identical(other.icon, _this.icon) || other.icon == _this.icon)&&(identical(other.haptics, _this.haptics) || other.haptics == _this.haptics)&&(identical(other.solidGlass, _this.solidGlass) || other.solidGlass == _this.solidGlass)&&(identical(other.sidebarFolded, _this.sidebarFolded) || other.sidebarFolded == _this.sidebarFolded)&&(identical(other.welcomePassed, _this.welcomePassed) || other.welcomePassed == _this.welcomePassed)&&(identical(other.signedInBefore, _this.signedInBefore) || other.signedInBefore == _this.signedInBefore)&&(identical(other.endedByServer, _this.endedByServer) || other.endedByServer == _this.endedByServer)&&(identical(other.language, _this.language) || other.language == _this.language)&&(identical(other.accountId, _this.accountId) || other.accountId == _this.accountId));
}


@override
int get hashCode {
  final _this = this as DeviceSettings;
  return Object.hash(runtimeType,_this.theme,_this.icon,_this.haptics,_this.solidGlass,_this.sidebarFolded,_this.welcomePassed,_this.signedInBefore,_this.endedByServer,_this.language,_this.accountId);
}

@override
String toString() {
  final _this = this as DeviceSettings;
  return 'DeviceSettings(theme: ${_this.theme}, icon: ${_this.icon}, haptics: ${_this.haptics}, solidGlass: ${_this.solidGlass}, sidebarFolded: ${_this.sidebarFolded}, welcomePassed: ${_this.welcomePassed}, signedInBefore: ${_this.signedInBefore}, endedByServer: ${_this.endedByServer}, language: ${_this.language}, accountId: ${_this.accountId})';
}


}

/// @nodoc
abstract mixin class $DeviceSettingsCopyWith<$Res>  {
  factory $DeviceSettingsCopyWith(DeviceSettings value, $Res Function(DeviceSettings) _then) = _$DeviceSettingsCopyWithImpl;
@useResult
$Res call({
 ThemeMode theme, AppIconColor icon, bool haptics, bool solidGlass, bool sidebarFolded, bool welcomePassed, bool signedInBefore, bool endedByServer, String? language, String? accountId
});




}
/// @nodoc
class _$DeviceSettingsCopyWithImpl<$Res>
    implements $DeviceSettingsCopyWith<$Res> {
  _$DeviceSettingsCopyWithImpl(this._self, this._then);

  final DeviceSettings _self;
  final $Res Function(DeviceSettings) _then;

/// Create a copy of DeviceSettings
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? theme = null,Object? icon = null,Object? haptics = null,Object? solidGlass = null,Object? sidebarFolded = null,Object? welcomePassed = null,Object? signedInBefore = null,Object? endedByServer = null,Object? language = freezed,Object? accountId = freezed,}) {
  return _then(DeviceSettings(
theme: null == theme ? _self.theme : theme // ignore: cast_nullable_to_non_nullable
as ThemeMode,icon: null == icon ? _self.icon : icon // ignore: cast_nullable_to_non_nullable
as AppIconColor,haptics: null == haptics ? _self.haptics : haptics // ignore: cast_nullable_to_non_nullable
as bool,solidGlass: null == solidGlass ? _self.solidGlass : solidGlass // ignore: cast_nullable_to_non_nullable
as bool,sidebarFolded: null == sidebarFolded ? _self.sidebarFolded : sidebarFolded // ignore: cast_nullable_to_non_nullable
as bool,welcomePassed: null == welcomePassed ? _self.welcomePassed : welcomePassed // ignore: cast_nullable_to_non_nullable
as bool,signedInBefore: null == signedInBefore ? _self.signedInBefore : signedInBefore // ignore: cast_nullable_to_non_nullable
as bool,endedByServer: null == endedByServer ? _self.endedByServer : endedByServer // ignore: cast_nullable_to_non_nullable
as bool,language: freezed == language ? _self.language : language // ignore: cast_nullable_to_non_nullable
as String?,accountId: freezed == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [DeviceSettings].
extension DeviceSettingsPatterns on DeviceSettings {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DeviceSettings value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DeviceSettings() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DeviceSettings value)  $default,){
final _that = this;
switch (_that) {
case _DeviceSettings():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DeviceSettings value)?  $default,){
final _that = this;
switch (_that) {
case _DeviceSettings() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( ThemeMode theme,  AppIconColor icon,  bool haptics,  bool solidGlass,  bool sidebarFolded,  bool welcomePassed,  bool signedInBefore,  bool endedByServer,  String? language,  String? accountId)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DeviceSettings() when $default != null:
return $default(_that.theme,_that.icon,_that.haptics,_that.solidGlass,_that.sidebarFolded,_that.welcomePassed,_that.signedInBefore,_that.endedByServer,_that.language,_that.accountId);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( ThemeMode theme,  AppIconColor icon,  bool haptics,  bool solidGlass,  bool sidebarFolded,  bool welcomePassed,  bool signedInBefore,  bool endedByServer,  String? language,  String? accountId)  $default,) {final _that = this;
switch (_that) {
case _DeviceSettings():
return $default(_that.theme,_that.icon,_that.haptics,_that.solidGlass,_that.sidebarFolded,_that.welcomePassed,_that.signedInBefore,_that.endedByServer,_that.language,_that.accountId);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( ThemeMode theme,  AppIconColor icon,  bool haptics,  bool solidGlass,  bool sidebarFolded,  bool welcomePassed,  bool signedInBefore,  bool endedByServer,  String? language,  String? accountId)?  $default,) {final _that = this;
switch (_that) {
case _DeviceSettings() when $default != null:
return $default(_that.theme,_that.icon,_that.haptics,_that.solidGlass,_that.sidebarFolded,_that.welcomePassed,_that.signedInBefore,_that.endedByServer,_that.language,_that.accountId);case _:
  return null;

}
}

}

/// @nodoc


class _DeviceSettings implements DeviceSettings {
  const _DeviceSettings({this.theme = ThemeMode.system, this.icon = AppIconColor.original, this.haptics = true, this.solidGlass = false, this.sidebarFolded = false, this.welcomePassed = false, this.signedInBefore = false, this.endedByServer = false, this.language, this.accountId});
  

@override@JsonKey() final  ThemeMode theme;
@override@JsonKey() final  AppIconColor icon;
@override@JsonKey() final  bool haptics;
@override@JsonKey() final  bool solidGlass;
/// As the user left the side bar in a wide window.
@override@JsonKey() final  bool sidebarFolded;
/// The start button of Welcome was pressed. Welcome never shows again on
/// this device, also not after signing out.
@override@JsonKey() final  bool welcomePassed;
/// An account was open here once, so the app asks to sign in and no longer
/// to make one. Signing out keeps it. The account tells it to the pages.
@override@JsonKey() final  bool signedInBefore;
/// The server signed this device out. Signing in says so until somebody
/// enters, or signs out by themself. The account tells it to the pages.
@override@JsonKey() final  bool endedByServer;
/// The language of the account that is open, or the last one that was used
/// here. Null follows the device.
@override final  String? language;
/// The account that opens with the app.
@override final  String? accountId;

/// Create a copy of DeviceSettings
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DeviceSettingsCopyWith<_DeviceSettings> get copyWith => __$DeviceSettingsCopyWithImpl<_DeviceSettings>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _DeviceSettings&&(identical(other.theme, theme) || other.theme == theme)&&(identical(other.icon, icon) || other.icon == icon)&&(identical(other.haptics, haptics) || other.haptics == haptics)&&(identical(other.solidGlass, solidGlass) || other.solidGlass == solidGlass)&&(identical(other.sidebarFolded, sidebarFolded) || other.sidebarFolded == sidebarFolded)&&(identical(other.welcomePassed, welcomePassed) || other.welcomePassed == welcomePassed)&&(identical(other.signedInBefore, signedInBefore) || other.signedInBefore == signedInBefore)&&(identical(other.endedByServer, endedByServer) || other.endedByServer == endedByServer)&&(identical(other.language, language) || other.language == language)&&(identical(other.accountId, accountId) || other.accountId == accountId));
}


@override
int get hashCode {
    return Object.hash(runtimeType,theme,icon,haptics,solidGlass,sidebarFolded,welcomePassed,signedInBefore,endedByServer,language,accountId);
}

@override
String toString() {
    return 'DeviceSettings(theme: $theme, icon: $icon, haptics: $haptics, solidGlass: $solidGlass, sidebarFolded: $sidebarFolded, welcomePassed: $welcomePassed, signedInBefore: $signedInBefore, endedByServer: $endedByServer, language: $language, accountId: $accountId)';
}


}

/// @nodoc
abstract mixin class _$DeviceSettingsCopyWith<$Res> implements $DeviceSettingsCopyWith<$Res> {
  factory _$DeviceSettingsCopyWith(_DeviceSettings value, $Res Function(_DeviceSettings) _then) = __$DeviceSettingsCopyWithImpl;
@override @useResult
$Res call({
 ThemeMode theme, AppIconColor icon, bool haptics, bool solidGlass, bool sidebarFolded, bool welcomePassed, bool signedInBefore, bool endedByServer, String? language, String? accountId
});




}
/// @nodoc
class __$DeviceSettingsCopyWithImpl<$Res>
    implements _$DeviceSettingsCopyWith<$Res> {
  __$DeviceSettingsCopyWithImpl(this._self, this._then);

  final _DeviceSettings _self;
  final $Res Function(_DeviceSettings) _then;

/// Create a copy of DeviceSettings
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? theme = null,Object? icon = null,Object? haptics = null,Object? solidGlass = null,Object? sidebarFolded = null,Object? welcomePassed = null,Object? signedInBefore = null,Object? endedByServer = null,Object? language = freezed,Object? accountId = freezed,}) {
  return _then(_DeviceSettings(
theme: null == theme ? _self.theme : theme // ignore: cast_nullable_to_non_nullable
as ThemeMode,icon: null == icon ? _self.icon : icon // ignore: cast_nullable_to_non_nullable
as AppIconColor,haptics: null == haptics ? _self.haptics : haptics // ignore: cast_nullable_to_non_nullable
as bool,solidGlass: null == solidGlass ? _self.solidGlass : solidGlass // ignore: cast_nullable_to_non_nullable
as bool,sidebarFolded: null == sidebarFolded ? _self.sidebarFolded : sidebarFolded // ignore: cast_nullable_to_non_nullable
as bool,welcomePassed: null == welcomePassed ? _self.welcomePassed : welcomePassed // ignore: cast_nullable_to_non_nullable
as bool,signedInBefore: null == signedInBefore ? _self.signedInBefore : signedInBefore // ignore: cast_nullable_to_non_nullable
as bool,endedByServer: null == endedByServer ? _self.endedByServer : endedByServer // ignore: cast_nullable_to_non_nullable
as bool,language: freezed == language ? _self.language : language // ignore: cast_nullable_to_non_nullable
as String?,accountId: freezed == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
