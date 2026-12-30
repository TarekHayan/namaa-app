// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'welcome_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$WelcomeHand {

 WelcomeTarget get spot; Duration get glide; bool get pressed;/// It pulls the piece to its place, on the computer.
 bool get pulls;
/// Create a copy of WelcomeHand
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WelcomeHandCopyWith<WelcomeHand> get copyWith => _$WelcomeHandCopyWithImpl<WelcomeHand>(this as WelcomeHand, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as WelcomeHand;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WelcomeHand&&(identical(other.spot, _this.spot) || other.spot == _this.spot)&&(identical(other.glide, _this.glide) || other.glide == _this.glide)&&(identical(other.pressed, _this.pressed) || other.pressed == _this.pressed)&&(identical(other.pulls, _this.pulls) || other.pulls == _this.pulls));
}


@override
int get hashCode {
  final _this = this as WelcomeHand;
  return Object.hash(runtimeType,_this.spot,_this.glide,_this.pressed,_this.pulls);
}

@override
String toString() {
  final _this = this as WelcomeHand;
  return 'WelcomeHand(spot: ${_this.spot}, glide: ${_this.glide}, pressed: ${_this.pressed}, pulls: ${_this.pulls})';
}


}

/// @nodoc
abstract mixin class $WelcomeHandCopyWith<$Res>  {
  factory $WelcomeHandCopyWith(WelcomeHand value, $Res Function(WelcomeHand) _then) = _$WelcomeHandCopyWithImpl;
@useResult
$Res call({
 WelcomeTarget spot, Duration glide, bool pressed, bool pulls
});




}
/// @nodoc
class _$WelcomeHandCopyWithImpl<$Res>
    implements $WelcomeHandCopyWith<$Res> {
  _$WelcomeHandCopyWithImpl(this._self, this._then);

  final WelcomeHand _self;
  final $Res Function(WelcomeHand) _then;

/// Create a copy of WelcomeHand
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? spot = null,Object? glide = null,Object? pressed = null,Object? pulls = null,}) {
  return _then(WelcomeHand(
null == spot ? _self.spot : spot // ignore: cast_nullable_to_non_nullable
as WelcomeTarget,glide: null == glide ? _self.glide : glide // ignore: cast_nullable_to_non_nullable
as Duration,pressed: null == pressed ? _self.pressed : pressed // ignore: cast_nullable_to_non_nullable
as bool,pulls: null == pulls ? _self.pulls : pulls // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [WelcomeHand].
extension WelcomeHandPatterns on WelcomeHand {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _WelcomeHand value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _WelcomeHand() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _WelcomeHand value)  $default,){
final _that = this;
switch (_that) {
case _WelcomeHand():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _WelcomeHand value)?  $default,){
final _that = this;
switch (_that) {
case _WelcomeHand() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( WelcomeTarget spot,  Duration glide,  bool pressed,  bool pulls)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _WelcomeHand() when $default != null:
return $default(_that.spot,_that.glide,_that.pressed,_that.pulls);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( WelcomeTarget spot,  Duration glide,  bool pressed,  bool pulls)  $default,) {final _that = this;
switch (_that) {
case _WelcomeHand():
return $default(_that.spot,_that.glide,_that.pressed,_that.pulls);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( WelcomeTarget spot,  Duration glide,  bool pressed,  bool pulls)?  $default,) {final _that = this;
switch (_that) {
case _WelcomeHand() when $default != null:
return $default(_that.spot,_that.glide,_that.pressed,_that.pulls);case _:
  return null;

}
}

}

/// @nodoc


class _WelcomeHand implements WelcomeHand {
  const _WelcomeHand(this.spot, {this.glide = const Duration(milliseconds: 480), this.pressed = false, this.pulls = false});
  

@override final  WelcomeTarget spot;
@override@JsonKey() final  Duration glide;
@override@JsonKey() final  bool pressed;
/// It pulls the piece to its place, on the computer.
@override@JsonKey() final  bool pulls;

/// Create a copy of WelcomeHand
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WelcomeHandCopyWith<_WelcomeHand> get copyWith => __$WelcomeHandCopyWithImpl<_WelcomeHand>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _WelcomeHand&&(identical(other.spot, spot) || other.spot == spot)&&(identical(other.glide, glide) || other.glide == glide)&&(identical(other.pressed, pressed) || other.pressed == pressed)&&(identical(other.pulls, pulls) || other.pulls == pulls));
}


@override
int get hashCode {
    return Object.hash(runtimeType,spot,glide,pressed,pulls);
}

@override
String toString() {
    return 'WelcomeHand(spot: $spot, glide: $glide, pressed: $pressed, pulls: $pulls)';
}


}

/// @nodoc
abstract mixin class _$WelcomeHandCopyWith<$Res> implements $WelcomeHandCopyWith<$Res> {
  factory _$WelcomeHandCopyWith(_WelcomeHand value, $Res Function(_WelcomeHand) _then) = __$WelcomeHandCopyWithImpl;
@override @useResult
$Res call({
 WelcomeTarget spot, Duration glide, bool pressed, bool pulls
});




}
/// @nodoc
class __$WelcomeHandCopyWithImpl<$Res>
    implements _$WelcomeHandCopyWith<$Res> {
  __$WelcomeHandCopyWithImpl(this._self, this._then);

  final _WelcomeHand _self;
  final $Res Function(_WelcomeHand) _then;

/// Create a copy of WelcomeHand
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? spot = null,Object? glide = null,Object? pressed = null,Object? pulls = null,}) {
  return _then(_WelcomeHand(
null == spot ? _self.spot : spot // ignore: cast_nullable_to_non_nullable
as WelcomeTarget,glide: null == glide ? _self.glide : glide // ignore: cast_nullable_to_non_nullable
as Duration,pressed: null == pressed ? _self.pressed : pressed // ignore: cast_nullable_to_non_nullable
as bool,pulls: null == pulls ? _self.pulls : pulls // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc
mixin _$WelcomeState {

 WelcomeScene get scene;/// Grows each time a scene starts, also when it is the same one again.
 int get round;/// The furthest scene that opens at once.
 WelcomeScene get reached;/// The seed has not grown yet: only the plant shows.
 bool get opening;/// The plant answers to the finger, the mouse and the phone.
 bool get awakePlant;/// What the scene asks for is done, so the story can go on.
 bool get done; bool get touched;/// The scene says its second line.
 bool get told; WelcomeHint? get hint; WelcomeHand? get hand;/// The hand is on the Space key.
 bool get handOnSpace;/// Touches of the plant, up to 4.
 int get pokes;/// Pieces that are not in their place, and those that came to life in it.
 Set<WelcomePiece> get loose; Set<WelcomePiece> get settled; Set<WelcomePiece> get chosen;/// Only the chosen pieces show, and they fill the stage.
 bool get onlyChosen; List<WelcomeRacer> get friends;/// From 0, the start, to 1, the flag.
 Map<WelcomeRacer, double> get race; WelcomeRacer? get winner;/// The tasks of the shared project.
 List<bool> get project; bool get online;/// The tasks on the device of the user, and on the other one.
 List<bool> get here; List<bool> get there;/// The start button was pressed.
 bool get leaving;
/// Create a copy of WelcomeState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WelcomeStateCopyWith<WelcomeState> get copyWith => _$WelcomeStateCopyWithImpl<WelcomeState>(this as WelcomeState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as WelcomeState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WelcomeState&&(identical(other.scene, _this.scene) || other.scene == _this.scene)&&(identical(other.round, _this.round) || other.round == _this.round)&&(identical(other.reached, _this.reached) || other.reached == _this.reached)&&(identical(other.opening, _this.opening) || other.opening == _this.opening)&&(identical(other.awakePlant, _this.awakePlant) || other.awakePlant == _this.awakePlant)&&(identical(other.done, _this.done) || other.done == _this.done)&&(identical(other.touched, _this.touched) || other.touched == _this.touched)&&(identical(other.told, _this.told) || other.told == _this.told)&&(identical(other.hint, _this.hint) || other.hint == _this.hint)&&(identical(other.hand, _this.hand) || other.hand == _this.hand)&&(identical(other.handOnSpace, _this.handOnSpace) || other.handOnSpace == _this.handOnSpace)&&(identical(other.pokes, _this.pokes) || other.pokes == _this.pokes)&&const DeepCollectionEquality().equals(other.loose, _this.loose)&&const DeepCollectionEquality().equals(other.settled, _this.settled)&&const DeepCollectionEquality().equals(other.chosen, _this.chosen)&&(identical(other.onlyChosen, _this.onlyChosen) || other.onlyChosen == _this.onlyChosen)&&const DeepCollectionEquality().equals(other.friends, _this.friends)&&const DeepCollectionEquality().equals(other.race, _this.race)&&(identical(other.winner, _this.winner) || other.winner == _this.winner)&&const DeepCollectionEquality().equals(other.project, _this.project)&&(identical(other.online, _this.online) || other.online == _this.online)&&const DeepCollectionEquality().equals(other.here, _this.here)&&const DeepCollectionEquality().equals(other.there, _this.there)&&(identical(other.leaving, _this.leaving) || other.leaving == _this.leaving));
}


@override
int get hashCode {
  final _this = this as WelcomeState;
  return Object.hashAll([runtimeType,_this.scene,_this.round,_this.reached,_this.opening,_this.awakePlant,_this.done,_this.touched,_this.told,_this.hint,_this.hand,_this.handOnSpace,_this.pokes,const DeepCollectionEquality().hash(_this.loose),const DeepCollectionEquality().hash(_this.settled),const DeepCollectionEquality().hash(_this.chosen),_this.onlyChosen,const DeepCollectionEquality().hash(_this.friends),const DeepCollectionEquality().hash(_this.race),_this.winner,const DeepCollectionEquality().hash(_this.project),_this.online,const DeepCollectionEquality().hash(_this.here),const DeepCollectionEquality().hash(_this.there),_this.leaving]);
}

@override
String toString() {
  final _this = this as WelcomeState;
  return 'WelcomeState(scene: ${_this.scene}, round: ${_this.round}, reached: ${_this.reached}, opening: ${_this.opening}, awakePlant: ${_this.awakePlant}, done: ${_this.done}, touched: ${_this.touched}, told: ${_this.told}, hint: ${_this.hint}, hand: ${_this.hand}, handOnSpace: ${_this.handOnSpace}, pokes: ${_this.pokes}, loose: ${_this.loose}, settled: ${_this.settled}, chosen: ${_this.chosen}, onlyChosen: ${_this.onlyChosen}, friends: ${_this.friends}, race: ${_this.race}, winner: ${_this.winner}, project: ${_this.project}, online: ${_this.online}, here: ${_this.here}, there: ${_this.there}, leaving: ${_this.leaving})';
}


}

/// @nodoc
abstract mixin class $WelcomeStateCopyWith<$Res>  {
  factory $WelcomeStateCopyWith(WelcomeState value, $Res Function(WelcomeState) _then) = _$WelcomeStateCopyWithImpl;
@useResult
$Res call({
 WelcomeScene scene, int round, WelcomeScene reached, bool opening, bool awakePlant, bool done, bool touched, bool told, WelcomeHint? hint, WelcomeHand? hand, bool handOnSpace, int pokes, Set<WelcomePiece> loose, Set<WelcomePiece> settled, Set<WelcomePiece> chosen, bool onlyChosen, List<WelcomeRacer> friends, Map<WelcomeRacer, double> race, WelcomeRacer? winner, List<bool> project, bool online, List<bool> here, List<bool> there, bool leaving
});


$WelcomeHandCopyWith<$Res>? get hand;

}
/// @nodoc
class _$WelcomeStateCopyWithImpl<$Res>
    implements $WelcomeStateCopyWith<$Res> {
  _$WelcomeStateCopyWithImpl(this._self, this._then);

  final WelcomeState _self;
  final $Res Function(WelcomeState) _then;

/// Create a copy of WelcomeState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? scene = null,Object? round = null,Object? reached = null,Object? opening = null,Object? awakePlant = null,Object? done = null,Object? touched = null,Object? told = null,Object? hint = freezed,Object? hand = freezed,Object? handOnSpace = null,Object? pokes = null,Object? loose = null,Object? settled = null,Object? chosen = null,Object? onlyChosen = null,Object? friends = null,Object? race = null,Object? winner = freezed,Object? project = null,Object? online = null,Object? here = null,Object? there = null,Object? leaving = null,}) {
  return _then(WelcomeState(
scene: null == scene ? _self.scene : scene // ignore: cast_nullable_to_non_nullable
as WelcomeScene,round: null == round ? _self.round : round // ignore: cast_nullable_to_non_nullable
as int,reached: null == reached ? _self.reached : reached // ignore: cast_nullable_to_non_nullable
as WelcomeScene,opening: null == opening ? _self.opening : opening // ignore: cast_nullable_to_non_nullable
as bool,awakePlant: null == awakePlant ? _self.awakePlant : awakePlant // ignore: cast_nullable_to_non_nullable
as bool,done: null == done ? _self.done : done // ignore: cast_nullable_to_non_nullable
as bool,touched: null == touched ? _self.touched : touched // ignore: cast_nullable_to_non_nullable
as bool,told: null == told ? _self.told : told // ignore: cast_nullable_to_non_nullable
as bool,hint: freezed == hint ? _self.hint : hint // ignore: cast_nullable_to_non_nullable
as WelcomeHint?,hand: freezed == hand ? _self.hand : hand // ignore: cast_nullable_to_non_nullable
as WelcomeHand?,handOnSpace: null == handOnSpace ? _self.handOnSpace : handOnSpace // ignore: cast_nullable_to_non_nullable
as bool,pokes: null == pokes ? _self.pokes : pokes // ignore: cast_nullable_to_non_nullable
as int,loose: null == loose ? _self.loose : loose // ignore: cast_nullable_to_non_nullable
as Set<WelcomePiece>,settled: null == settled ? _self.settled : settled // ignore: cast_nullable_to_non_nullable
as Set<WelcomePiece>,chosen: null == chosen ? _self.chosen : chosen // ignore: cast_nullable_to_non_nullable
as Set<WelcomePiece>,onlyChosen: null == onlyChosen ? _self.onlyChosen : onlyChosen // ignore: cast_nullable_to_non_nullable
as bool,friends: null == friends ? _self.friends : friends // ignore: cast_nullable_to_non_nullable
as List<WelcomeRacer>,race: null == race ? _self.race : race // ignore: cast_nullable_to_non_nullable
as Map<WelcomeRacer, double>,winner: freezed == winner ? _self.winner : winner // ignore: cast_nullable_to_non_nullable
as WelcomeRacer?,project: null == project ? _self.project : project // ignore: cast_nullable_to_non_nullable
as List<bool>,online: null == online ? _self.online : online // ignore: cast_nullable_to_non_nullable
as bool,here: null == here ? _self.here : here // ignore: cast_nullable_to_non_nullable
as List<bool>,there: null == there ? _self.there : there // ignore: cast_nullable_to_non_nullable
as List<bool>,leaving: null == leaving ? _self.leaving : leaving // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}
/// Create a copy of WelcomeState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$WelcomeHandCopyWith<$Res>? get hand {
    if (_self.hand == null) {
    return null;
  }

  return $WelcomeHandCopyWith<$Res>(_self.hand!, (value) {
    return _then(_self.copyWith(hand: value));
  });
}
}


/// Adds pattern-matching-related methods to [WelcomeState].
extension WelcomeStatePatterns on WelcomeState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _WelcomeState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _WelcomeState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _WelcomeState value)  $default,){
final _that = this;
switch (_that) {
case _WelcomeState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _WelcomeState value)?  $default,){
final _that = this;
switch (_that) {
case _WelcomeState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( WelcomeScene scene,  int round,  WelcomeScene reached,  bool opening,  bool awakePlant,  bool done,  bool touched,  bool told,  WelcomeHint? hint,  WelcomeHand? hand,  bool handOnSpace,  int pokes,  Set<WelcomePiece> loose,  Set<WelcomePiece> settled,  Set<WelcomePiece> chosen,  bool onlyChosen,  List<WelcomeRacer> friends,  Map<WelcomeRacer, double> race,  WelcomeRacer? winner,  List<bool> project,  bool online,  List<bool> here,  List<bool> there,  bool leaving)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _WelcomeState() when $default != null:
return $default(_that.scene,_that.round,_that.reached,_that.opening,_that.awakePlant,_that.done,_that.touched,_that.told,_that.hint,_that.hand,_that.handOnSpace,_that.pokes,_that.loose,_that.settled,_that.chosen,_that.onlyChosen,_that.friends,_that.race,_that.winner,_that.project,_that.online,_that.here,_that.there,_that.leaving);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( WelcomeScene scene,  int round,  WelcomeScene reached,  bool opening,  bool awakePlant,  bool done,  bool touched,  bool told,  WelcomeHint? hint,  WelcomeHand? hand,  bool handOnSpace,  int pokes,  Set<WelcomePiece> loose,  Set<WelcomePiece> settled,  Set<WelcomePiece> chosen,  bool onlyChosen,  List<WelcomeRacer> friends,  Map<WelcomeRacer, double> race,  WelcomeRacer? winner,  List<bool> project,  bool online,  List<bool> here,  List<bool> there,  bool leaving)  $default,) {final _that = this;
switch (_that) {
case _WelcomeState():
return $default(_that.scene,_that.round,_that.reached,_that.opening,_that.awakePlant,_that.done,_that.touched,_that.told,_that.hint,_that.hand,_that.handOnSpace,_that.pokes,_that.loose,_that.settled,_that.chosen,_that.onlyChosen,_that.friends,_that.race,_that.winner,_that.project,_that.online,_that.here,_that.there,_that.leaving);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( WelcomeScene scene,  int round,  WelcomeScene reached,  bool opening,  bool awakePlant,  bool done,  bool touched,  bool told,  WelcomeHint? hint,  WelcomeHand? hand,  bool handOnSpace,  int pokes,  Set<WelcomePiece> loose,  Set<WelcomePiece> settled,  Set<WelcomePiece> chosen,  bool onlyChosen,  List<WelcomeRacer> friends,  Map<WelcomeRacer, double> race,  WelcomeRacer? winner,  List<bool> project,  bool online,  List<bool> here,  List<bool> there,  bool leaving)?  $default,) {final _that = this;
switch (_that) {
case _WelcomeState() when $default != null:
return $default(_that.scene,_that.round,_that.reached,_that.opening,_that.awakePlant,_that.done,_that.touched,_that.told,_that.hint,_that.hand,_that.handOnSpace,_that.pokes,_that.loose,_that.settled,_that.chosen,_that.onlyChosen,_that.friends,_that.race,_that.winner,_that.project,_that.online,_that.here,_that.there,_that.leaving);case _:
  return null;

}
}

}

/// @nodoc


class _WelcomeState extends WelcomeState {
  const _WelcomeState({this.scene = WelcomeScene.plant, this.round = 0, this.reached = WelcomeScene.plant, this.opening = false, this.awakePlant = false, this.done = false, this.touched = false, this.told = false, this.hint, this.hand, this.handOnSpace = false, this.pokes = 0,  Set<WelcomePiece> loose = const <WelcomePiece>{},  Set<WelcomePiece> settled = const <WelcomePiece>{},  Set<WelcomePiece> chosen = const <WelcomePiece>{}, this.onlyChosen = false,  List<WelcomeRacer> friends = const <WelcomeRacer>[],  Map<WelcomeRacer, double> race = const <WelcomeRacer, double>{}, this.winner,  List<bool> project = const [false, false, false], this.online = false,  List<bool> here = const [false, false, false],  List<bool> there = const [false, false, false], this.leaving = false}): _loose = loose,_settled = settled,_chosen = chosen,_friends = friends,_race = race,_project = project,_here = here,_there = there,super._();
  

@override@JsonKey() final  WelcomeScene scene;
/// Grows each time a scene starts, also when it is the same one again.
@override@JsonKey() final  int round;
/// The furthest scene that opens at once.
@override@JsonKey() final  WelcomeScene reached;
/// The seed has not grown yet: only the plant shows.
@override@JsonKey() final  bool opening;
/// The plant answers to the finger, the mouse and the phone.
@override@JsonKey() final  bool awakePlant;
/// What the scene asks for is done, so the story can go on.
@override@JsonKey() final  bool done;
@override@JsonKey() final  bool touched;
/// The scene says its second line.
@override@JsonKey() final  bool told;
@override final  WelcomeHint? hint;
@override final  WelcomeHand? hand;
/// The hand is on the Space key.
@override@JsonKey() final  bool handOnSpace;
/// Touches of the plant, up to 4.
@override@JsonKey() final  int pokes;
/// Pieces that are not in their place, and those that came to life in it.
 final  Set<WelcomePiece> _loose;
/// Pieces that are not in their place, and those that came to life in it.
@override@JsonKey() Set<WelcomePiece> get loose {
  if (_loose is EqualUnmodifiableSetView) return _loose;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_loose);
}

 final  Set<WelcomePiece> _settled;
@override@JsonKey() Set<WelcomePiece> get settled {
  if (_settled is EqualUnmodifiableSetView) return _settled;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_settled);
}

 final  Set<WelcomePiece> _chosen;
@override@JsonKey() Set<WelcomePiece> get chosen {
  if (_chosen is EqualUnmodifiableSetView) return _chosen;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_chosen);
}

/// Only the chosen pieces show, and they fill the stage.
@override@JsonKey() final  bool onlyChosen;
 final  List<WelcomeRacer> _friends;
@override@JsonKey() List<WelcomeRacer> get friends {
  if (_friends is EqualUnmodifiableListView) return _friends;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_friends);
}

/// From 0, the start, to 1, the flag.
 final  Map<WelcomeRacer, double> _race;
/// From 0, the start, to 1, the flag.
@override@JsonKey() Map<WelcomeRacer, double> get race {
  if (_race is EqualUnmodifiableMapView) return _race;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_race);
}

@override final  WelcomeRacer? winner;
/// The tasks of the shared project.
 final  List<bool> _project;
/// The tasks of the shared project.
@override@JsonKey() List<bool> get project {
  if (_project is EqualUnmodifiableListView) return _project;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_project);
}

@override@JsonKey() final  bool online;
/// The tasks on the device of the user, and on the other one.
 final  List<bool> _here;
/// The tasks on the device of the user, and on the other one.
@override@JsonKey() List<bool> get here {
  if (_here is EqualUnmodifiableListView) return _here;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_here);
}

 final  List<bool> _there;
@override@JsonKey() List<bool> get there {
  if (_there is EqualUnmodifiableListView) return _there;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_there);
}

/// The start button was pressed.
@override@JsonKey() final  bool leaving;

/// Create a copy of WelcomeState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WelcomeStateCopyWith<_WelcomeState> get copyWith => __$WelcomeStateCopyWithImpl<_WelcomeState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _WelcomeState&&(identical(other.scene, scene) || other.scene == scene)&&(identical(other.round, round) || other.round == round)&&(identical(other.reached, reached) || other.reached == reached)&&(identical(other.opening, opening) || other.opening == opening)&&(identical(other.awakePlant, awakePlant) || other.awakePlant == awakePlant)&&(identical(other.done, done) || other.done == done)&&(identical(other.touched, touched) || other.touched == touched)&&(identical(other.told, told) || other.told == told)&&(identical(other.hint, hint) || other.hint == hint)&&(identical(other.hand, hand) || other.hand == hand)&&(identical(other.handOnSpace, handOnSpace) || other.handOnSpace == handOnSpace)&&(identical(other.pokes, pokes) || other.pokes == pokes)&&const DeepCollectionEquality().equals(other.loose, _loose)&&const DeepCollectionEquality().equals(other.settled, _settled)&&const DeepCollectionEquality().equals(other.chosen, _chosen)&&(identical(other.onlyChosen, onlyChosen) || other.onlyChosen == onlyChosen)&&const DeepCollectionEquality().equals(other.friends, _friends)&&const DeepCollectionEquality().equals(other.race, _race)&&(identical(other.winner, winner) || other.winner == winner)&&const DeepCollectionEquality().equals(other.project, _project)&&(identical(other.online, online) || other.online == online)&&const DeepCollectionEquality().equals(other.here, _here)&&const DeepCollectionEquality().equals(other.there, _there)&&(identical(other.leaving, leaving) || other.leaving == leaving));
}


@override
int get hashCode {
    return Object.hashAll([runtimeType,scene,round,reached,opening,awakePlant,done,touched,told,hint,hand,handOnSpace,pokes,const DeepCollectionEquality().hash(_loose),const DeepCollectionEquality().hash(_settled),const DeepCollectionEquality().hash(_chosen),onlyChosen,const DeepCollectionEquality().hash(_friends),const DeepCollectionEquality().hash(_race),winner,const DeepCollectionEquality().hash(_project),online,const DeepCollectionEquality().hash(_here),const DeepCollectionEquality().hash(_there),leaving]);
}

@override
String toString() {
    return 'WelcomeState(scene: $scene, round: $round, reached: $reached, opening: $opening, awakePlant: $awakePlant, done: $done, touched: $touched, told: $told, hint: $hint, hand: $hand, handOnSpace: $handOnSpace, pokes: $pokes, loose: $loose, settled: $settled, chosen: $chosen, onlyChosen: $onlyChosen, friends: $friends, race: $race, winner: $winner, project: $project, online: $online, here: $here, there: $there, leaving: $leaving)';
}


}

/// @nodoc
abstract mixin class _$WelcomeStateCopyWith<$Res> implements $WelcomeStateCopyWith<$Res> {
  factory _$WelcomeStateCopyWith(_WelcomeState value, $Res Function(_WelcomeState) _then) = __$WelcomeStateCopyWithImpl;
@override @useResult
$Res call({
 WelcomeScene scene, int round, WelcomeScene reached, bool opening, bool awakePlant, bool done, bool touched, bool told, WelcomeHint? hint, WelcomeHand? hand, bool handOnSpace, int pokes, Set<WelcomePiece> loose, Set<WelcomePiece> settled, Set<WelcomePiece> chosen, bool onlyChosen, List<WelcomeRacer> friends, Map<WelcomeRacer, double> race, WelcomeRacer? winner, List<bool> project, bool online, List<bool> here, List<bool> there, bool leaving
});


@override $WelcomeHandCopyWith<$Res>? get hand;

}
/// @nodoc
class __$WelcomeStateCopyWithImpl<$Res>
    implements _$WelcomeStateCopyWith<$Res> {
  __$WelcomeStateCopyWithImpl(this._self, this._then);

  final _WelcomeState _self;
  final $Res Function(_WelcomeState) _then;

/// Create a copy of WelcomeState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? scene = null,Object? round = null,Object? reached = null,Object? opening = null,Object? awakePlant = null,Object? done = null,Object? touched = null,Object? told = null,Object? hint = freezed,Object? hand = freezed,Object? handOnSpace = null,Object? pokes = null,Object? loose = null,Object? settled = null,Object? chosen = null,Object? onlyChosen = null,Object? friends = null,Object? race = null,Object? winner = freezed,Object? project = null,Object? online = null,Object? here = null,Object? there = null,Object? leaving = null,}) {
  return _then(_WelcomeState(
scene: null == scene ? _self.scene : scene // ignore: cast_nullable_to_non_nullable
as WelcomeScene,round: null == round ? _self.round : round // ignore: cast_nullable_to_non_nullable
as int,reached: null == reached ? _self.reached : reached // ignore: cast_nullable_to_non_nullable
as WelcomeScene,opening: null == opening ? _self.opening : opening // ignore: cast_nullable_to_non_nullable
as bool,awakePlant: null == awakePlant ? _self.awakePlant : awakePlant // ignore: cast_nullable_to_non_nullable
as bool,done: null == done ? _self.done : done // ignore: cast_nullable_to_non_nullable
as bool,touched: null == touched ? _self.touched : touched // ignore: cast_nullable_to_non_nullable
as bool,told: null == told ? _self.told : told // ignore: cast_nullable_to_non_nullable
as bool,hint: freezed == hint ? _self.hint : hint // ignore: cast_nullable_to_non_nullable
as WelcomeHint?,hand: freezed == hand ? _self.hand : hand // ignore: cast_nullable_to_non_nullable
as WelcomeHand?,handOnSpace: null == handOnSpace ? _self.handOnSpace : handOnSpace // ignore: cast_nullable_to_non_nullable
as bool,pokes: null == pokes ? _self.pokes : pokes // ignore: cast_nullable_to_non_nullable
as int,loose: null == loose ? _self._loose : loose // ignore: cast_nullable_to_non_nullable
as Set<WelcomePiece>,settled: null == settled ? _self._settled : settled // ignore: cast_nullable_to_non_nullable
as Set<WelcomePiece>,chosen: null == chosen ? _self._chosen : chosen // ignore: cast_nullable_to_non_nullable
as Set<WelcomePiece>,onlyChosen: null == onlyChosen ? _self.onlyChosen : onlyChosen // ignore: cast_nullable_to_non_nullable
as bool,friends: null == friends ? _self._friends : friends // ignore: cast_nullable_to_non_nullable
as List<WelcomeRacer>,race: null == race ? _self._race : race // ignore: cast_nullable_to_non_nullable
as Map<WelcomeRacer, double>,winner: freezed == winner ? _self.winner : winner // ignore: cast_nullable_to_non_nullable
as WelcomeRacer?,project: null == project ? _self._project : project // ignore: cast_nullable_to_non_nullable
as List<bool>,online: null == online ? _self.online : online // ignore: cast_nullable_to_non_nullable
as bool,here: null == here ? _self._here : here // ignore: cast_nullable_to_non_nullable
as List<bool>,there: null == there ? _self._there : there // ignore: cast_nullable_to_non_nullable
as List<bool>,leaving: null == leaving ? _self.leaving : leaving // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

/// Create a copy of WelcomeState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$WelcomeHandCopyWith<$Res>? get hand {
    if (_self.hand == null) {
    return null;
  }

  return $WelcomeHandCopyWith<$Res>(_self.hand!, (value) {
    return _then(_self.copyWith(hand: value));
  });
}
}

// dart format on
