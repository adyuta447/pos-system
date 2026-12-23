// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$CategoryView {

 String get id; String get name; bool get active;
/// Create a copy of CategoryView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CategoryViewCopyWith<CategoryView> get copyWith => _$CategoryViewCopyWithImpl<CategoryView>(this as CategoryView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CategoryView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CategoryView&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.active, _this.active) || other.active == _this.active));
}


@override
int get hashCode {
  final _this = this as CategoryView;
  return Object.hash(runtimeType,_this.id,_this.name,_this.active);
}

@override
String toString() {
  final _this = this as CategoryView;
  return 'CategoryView(id: ${_this.id}, name: ${_this.name}, active: ${_this.active})';
}


}

/// @nodoc
abstract mixin class $CategoryViewCopyWith<$Res>  {
  factory $CategoryViewCopyWith(CategoryView value, $Res Function(CategoryView) _then) = _$CategoryViewCopyWithImpl;
@useResult
$Res call({
 String id, String name, bool active
});




}
/// @nodoc
class _$CategoryViewCopyWithImpl<$Res>
    implements $CategoryViewCopyWith<$Res> {
  _$CategoryViewCopyWithImpl(this._self, this._then);

  final CategoryView _self;
  final $Res Function(CategoryView) _then;

/// Create a copy of CategoryView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? active = null,}) {
  return _then(CategoryView(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,active: null == active ? _self.active : active // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [CategoryView].
extension CategoryViewPatterns on CategoryView {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CategoryView value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CategoryView() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CategoryView value)  $default,){
final _that = this;
switch (_that) {
case _CategoryView():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CategoryView value)?  $default,){
final _that = this;
switch (_that) {
case _CategoryView() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  bool active)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CategoryView() when $default != null:
return $default(_that.id,_that.name,_that.active);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  bool active)  $default,) {final _that = this;
switch (_that) {
case _CategoryView():
return $default(_that.id,_that.name,_that.active);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  bool active)?  $default,) {final _that = this;
switch (_that) {
case _CategoryView() when $default != null:
return $default(_that.id,_that.name,_that.active);case _:
  return null;

}
}

}

/// @nodoc


class _CategoryView implements CategoryView {
  const _CategoryView({required this.id, required this.name, this.active = true});
  

@override final  String id;
@override final  String name;
@override@JsonKey() final  bool active;

/// Create a copy of CategoryView
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CategoryViewCopyWith<_CategoryView> get copyWith => __$CategoryViewCopyWithImpl<_CategoryView>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CategoryView&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.active, active) || other.active == active));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,name,active);
}

@override
String toString() {
    return 'CategoryView(id: $id, name: $name, active: $active)';
}


}

/// @nodoc
abstract mixin class _$CategoryViewCopyWith<$Res> implements $CategoryViewCopyWith<$Res> {
  factory _$CategoryViewCopyWith(_CategoryView value, $Res Function(_CategoryView) _then) = __$CategoryViewCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, bool active
});




}
/// @nodoc
class __$CategoryViewCopyWithImpl<$Res>
    implements _$CategoryViewCopyWith<$Res> {
  __$CategoryViewCopyWithImpl(this._self, this._then);

  final _CategoryView _self;
  final $Res Function(_CategoryView) _then;

/// Create a copy of CategoryView
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? active = null,}) {
  return _then(_CategoryView(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,active: null == active ? _self.active : active // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc
mixin _$SubcategoryView {

 String get id; String get categoryId; String get name; bool get active;
/// Create a copy of SubcategoryView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SubcategoryViewCopyWith<SubcategoryView> get copyWith => _$SubcategoryViewCopyWithImpl<SubcategoryView>(this as SubcategoryView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SubcategoryView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SubcategoryView&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.categoryId, _this.categoryId) || other.categoryId == _this.categoryId)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.active, _this.active) || other.active == _this.active));
}


@override
int get hashCode {
  final _this = this as SubcategoryView;
  return Object.hash(runtimeType,_this.id,_this.categoryId,_this.name,_this.active);
}

@override
String toString() {
  final _this = this as SubcategoryView;
  return 'SubcategoryView(id: ${_this.id}, categoryId: ${_this.categoryId}, name: ${_this.name}, active: ${_this.active})';
}


}

/// @nodoc
abstract mixin class $SubcategoryViewCopyWith<$Res>  {
  factory $SubcategoryViewCopyWith(SubcategoryView value, $Res Function(SubcategoryView) _then) = _$SubcategoryViewCopyWithImpl;
@useResult
$Res call({
 String id, String categoryId, String name, bool active
});




}
/// @nodoc
class _$SubcategoryViewCopyWithImpl<$Res>
    implements $SubcategoryViewCopyWith<$Res> {
  _$SubcategoryViewCopyWithImpl(this._self, this._then);

  final SubcategoryView _self;
  final $Res Function(SubcategoryView) _then;

/// Create a copy of SubcategoryView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? categoryId = null,Object? name = null,Object? active = null,}) {
  return _then(SubcategoryView(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,categoryId: null == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,active: null == active ? _self.active : active // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [SubcategoryView].
extension SubcategoryViewPatterns on SubcategoryView {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SubcategoryView value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SubcategoryView() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SubcategoryView value)  $default,){
final _that = this;
switch (_that) {
case _SubcategoryView():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SubcategoryView value)?  $default,){
final _that = this;
switch (_that) {
case _SubcategoryView() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String categoryId,  String name,  bool active)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SubcategoryView() when $default != null:
return $default(_that.id,_that.categoryId,_that.name,_that.active);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String categoryId,  String name,  bool active)  $default,) {final _that = this;
switch (_that) {
case _SubcategoryView():
return $default(_that.id,_that.categoryId,_that.name,_that.active);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String categoryId,  String name,  bool active)?  $default,) {final _that = this;
switch (_that) {
case _SubcategoryView() when $default != null:
return $default(_that.id,_that.categoryId,_that.name,_that.active);case _:
  return null;

}
}

}

/// @nodoc


class _SubcategoryView implements SubcategoryView {
  const _SubcategoryView({required this.id, required this.categoryId, required this.name, this.active = true});
  

@override final  String id;
@override final  String categoryId;
@override final  String name;
@override@JsonKey() final  bool active;

/// Create a copy of SubcategoryView
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SubcategoryViewCopyWith<_SubcategoryView> get copyWith => __$SubcategoryViewCopyWithImpl<_SubcategoryView>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SubcategoryView&&(identical(other.id, id) || other.id == id)&&(identical(other.categoryId, categoryId) || other.categoryId == categoryId)&&(identical(other.name, name) || other.name == name)&&(identical(other.active, active) || other.active == active));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,categoryId,name,active);
}

@override
String toString() {
    return 'SubcategoryView(id: $id, categoryId: $categoryId, name: $name, active: $active)';
}


}

/// @nodoc
abstract mixin class _$SubcategoryViewCopyWith<$Res> implements $SubcategoryViewCopyWith<$Res> {
  factory _$SubcategoryViewCopyWith(_SubcategoryView value, $Res Function(_SubcategoryView) _then) = __$SubcategoryViewCopyWithImpl;
@override @useResult
$Res call({
 String id, String categoryId, String name, bool active
});




}
/// @nodoc
class __$SubcategoryViewCopyWithImpl<$Res>
    implements _$SubcategoryViewCopyWith<$Res> {
  __$SubcategoryViewCopyWithImpl(this._self, this._then);

  final _SubcategoryView _self;
  final $Res Function(_SubcategoryView) _then;

/// Create a copy of SubcategoryView
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? categoryId = null,Object? name = null,Object? active = null,}) {
  return _then(_SubcategoryView(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,categoryId: null == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,active: null == active ? _self.active : active // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc
mixin _$WhatsappMessageView {

 String get id;/// Sudah dinormalisasi: 628…
 String get phone; WhatsappKind get kind; String get message; DateTime get sentAt; String? get receiptNo;
/// Create a copy of WhatsappMessageView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WhatsappMessageViewCopyWith<WhatsappMessageView> get copyWith => _$WhatsappMessageViewCopyWithImpl<WhatsappMessageView>(this as WhatsappMessageView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as WhatsappMessageView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WhatsappMessageView&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.phone, _this.phone) || other.phone == _this.phone)&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.message, _this.message) || other.message == _this.message)&&(identical(other.sentAt, _this.sentAt) || other.sentAt == _this.sentAt)&&(identical(other.receiptNo, _this.receiptNo) || other.receiptNo == _this.receiptNo));
}


@override
int get hashCode {
  final _this = this as WhatsappMessageView;
  return Object.hash(runtimeType,_this.id,_this.phone,_this.kind,_this.message,_this.sentAt,_this.receiptNo);
}

@override
String toString() {
  final _this = this as WhatsappMessageView;
  return 'WhatsappMessageView(id: ${_this.id}, phone: ${_this.phone}, kind: ${_this.kind}, message: ${_this.message}, sentAt: ${_this.sentAt}, receiptNo: ${_this.receiptNo})';
}


}

/// @nodoc
abstract mixin class $WhatsappMessageViewCopyWith<$Res>  {
  factory $WhatsappMessageViewCopyWith(WhatsappMessageView value, $Res Function(WhatsappMessageView) _then) = _$WhatsappMessageViewCopyWithImpl;
@useResult
$Res call({
 String id, String phone, WhatsappKind kind, String message, DateTime sentAt, String? receiptNo
});




}
/// @nodoc
class _$WhatsappMessageViewCopyWithImpl<$Res>
    implements $WhatsappMessageViewCopyWith<$Res> {
  _$WhatsappMessageViewCopyWithImpl(this._self, this._then);

  final WhatsappMessageView _self;
  final $Res Function(WhatsappMessageView) _then;

/// Create a copy of WhatsappMessageView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? phone = null,Object? kind = null,Object? message = null,Object? sentAt = null,Object? receiptNo = freezed,}) {
  return _then(WhatsappMessageView(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,phone: null == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as WhatsappKind,message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,sentAt: null == sentAt ? _self.sentAt : sentAt // ignore: cast_nullable_to_non_nullable
as DateTime,receiptNo: freezed == receiptNo ? _self.receiptNo : receiptNo // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [WhatsappMessageView].
extension WhatsappMessageViewPatterns on WhatsappMessageView {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _WhatsappMessageView value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _WhatsappMessageView() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _WhatsappMessageView value)  $default,){
final _that = this;
switch (_that) {
case _WhatsappMessageView():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _WhatsappMessageView value)?  $default,){
final _that = this;
switch (_that) {
case _WhatsappMessageView() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String phone,  WhatsappKind kind,  String message,  DateTime sentAt,  String? receiptNo)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _WhatsappMessageView() when $default != null:
return $default(_that.id,_that.phone,_that.kind,_that.message,_that.sentAt,_that.receiptNo);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String phone,  WhatsappKind kind,  String message,  DateTime sentAt,  String? receiptNo)  $default,) {final _that = this;
switch (_that) {
case _WhatsappMessageView():
return $default(_that.id,_that.phone,_that.kind,_that.message,_that.sentAt,_that.receiptNo);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String phone,  WhatsappKind kind,  String message,  DateTime sentAt,  String? receiptNo)?  $default,) {final _that = this;
switch (_that) {
case _WhatsappMessageView() when $default != null:
return $default(_that.id,_that.phone,_that.kind,_that.message,_that.sentAt,_that.receiptNo);case _:
  return null;

}
}

}

/// @nodoc


class _WhatsappMessageView implements WhatsappMessageView {
  const _WhatsappMessageView({required this.id, required this.phone, required this.kind, required this.message, required this.sentAt, this.receiptNo});
  

@override final  String id;
/// Sudah dinormalisasi: 628…
@override final  String phone;
@override final  WhatsappKind kind;
@override final  String message;
@override final  DateTime sentAt;
@override final  String? receiptNo;

/// Create a copy of WhatsappMessageView
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WhatsappMessageViewCopyWith<_WhatsappMessageView> get copyWith => __$WhatsappMessageViewCopyWithImpl<_WhatsappMessageView>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _WhatsappMessageView&&(identical(other.id, id) || other.id == id)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.message, message) || other.message == message)&&(identical(other.sentAt, sentAt) || other.sentAt == sentAt)&&(identical(other.receiptNo, receiptNo) || other.receiptNo == receiptNo));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,phone,kind,message,sentAt,receiptNo);
}

@override
String toString() {
    return 'WhatsappMessageView(id: $id, phone: $phone, kind: $kind, message: $message, sentAt: $sentAt, receiptNo: $receiptNo)';
}


}

/// @nodoc
abstract mixin class _$WhatsappMessageViewCopyWith<$Res> implements $WhatsappMessageViewCopyWith<$Res> {
  factory _$WhatsappMessageViewCopyWith(_WhatsappMessageView value, $Res Function(_WhatsappMessageView) _then) = __$WhatsappMessageViewCopyWithImpl;
@override @useResult
$Res call({
 String id, String phone, WhatsappKind kind, String message, DateTime sentAt, String? receiptNo
});




}
/// @nodoc
class __$WhatsappMessageViewCopyWithImpl<$Res>
    implements _$WhatsappMessageViewCopyWith<$Res> {
  __$WhatsappMessageViewCopyWithImpl(this._self, this._then);

  final _WhatsappMessageView _self;
  final $Res Function(_WhatsappMessageView) _then;

/// Create a copy of WhatsappMessageView
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? phone = null,Object? kind = null,Object? message = null,Object? sentAt = null,Object? receiptNo = freezed,}) {
  return _then(_WhatsappMessageView(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,phone: null == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as WhatsappKind,message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,sentAt: null == sentAt ? _self.sentAt : sentAt // ignore: cast_nullable_to_non_nullable
as DateTime,receiptNo: freezed == receiptNo ? _self.receiptNo : receiptNo // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
mixin _$ProductView {

 String get id; String get name; int get price; String get categoryId; String get categoryName;/// Opsional; selalu milik [categoryId] (dijaga repository).
 String? get subcategoryId; String get subcategoryName; String? get sku; String? get photoPath; int get stock; int get minStock; bool get active;/// Produk yang sudah pernah terjual hanya bisa dinonaktifkan, tidak dihapus.
 bool get hasSales;/// HPP per porsi (cache dari komponen biaya). Null = "HPP belum diatur", bukan 0.
 int? get hpp;/// Hanya terisi saat event harga aktif ([withEventPrice]): [price] lalu berisi harga event.
 int? get normalPrice; String? get eventName; DateTime? get eventEndAt;/// Terakhir diubah: edit, ubah stok, terjual, atau void.
 DateTime? get updatedAt;
/// Create a copy of ProductView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ProductViewCopyWith<ProductView> get copyWith => _$ProductViewCopyWithImpl<ProductView>(this as ProductView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ProductView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ProductView&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.price, _this.price) || other.price == _this.price)&&(identical(other.categoryId, _this.categoryId) || other.categoryId == _this.categoryId)&&(identical(other.categoryName, _this.categoryName) || other.categoryName == _this.categoryName)&&(identical(other.subcategoryId, _this.subcategoryId) || other.subcategoryId == _this.subcategoryId)&&(identical(other.subcategoryName, _this.subcategoryName) || other.subcategoryName == _this.subcategoryName)&&(identical(other.sku, _this.sku) || other.sku == _this.sku)&&(identical(other.photoPath, _this.photoPath) || other.photoPath == _this.photoPath)&&(identical(other.stock, _this.stock) || other.stock == _this.stock)&&(identical(other.minStock, _this.minStock) || other.minStock == _this.minStock)&&(identical(other.active, _this.active) || other.active == _this.active)&&(identical(other.hasSales, _this.hasSales) || other.hasSales == _this.hasSales)&&(identical(other.hpp, _this.hpp) || other.hpp == _this.hpp)&&(identical(other.normalPrice, _this.normalPrice) || other.normalPrice == _this.normalPrice)&&(identical(other.eventName, _this.eventName) || other.eventName == _this.eventName)&&(identical(other.eventEndAt, _this.eventEndAt) || other.eventEndAt == _this.eventEndAt)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt));
}


@override
int get hashCode {
  final _this = this as ProductView;
  return Object.hash(runtimeType,_this.id,_this.name,_this.price,_this.categoryId,_this.categoryName,_this.subcategoryId,_this.subcategoryName,_this.sku,_this.photoPath,_this.stock,_this.minStock,_this.active,_this.hasSales,_this.hpp,_this.normalPrice,_this.eventName,_this.eventEndAt,_this.updatedAt);
}

@override
String toString() {
  final _this = this as ProductView;
  return 'ProductView(id: ${_this.id}, name: ${_this.name}, price: ${_this.price}, categoryId: ${_this.categoryId}, categoryName: ${_this.categoryName}, subcategoryId: ${_this.subcategoryId}, subcategoryName: ${_this.subcategoryName}, sku: ${_this.sku}, photoPath: ${_this.photoPath}, stock: ${_this.stock}, minStock: ${_this.minStock}, active: ${_this.active}, hasSales: ${_this.hasSales}, hpp: ${_this.hpp}, normalPrice: ${_this.normalPrice}, eventName: ${_this.eventName}, eventEndAt: ${_this.eventEndAt}, updatedAt: ${_this.updatedAt})';
}


}

/// @nodoc
abstract mixin class $ProductViewCopyWith<$Res>  {
  factory $ProductViewCopyWith(ProductView value, $Res Function(ProductView) _then) = _$ProductViewCopyWithImpl;
@useResult
$Res call({
 String id, String name, int price, String categoryId, String categoryName, String? subcategoryId, String subcategoryName, String? sku, String? photoPath, int stock, int minStock, bool active, bool hasSales, int? hpp, int? normalPrice, String? eventName, DateTime? eventEndAt, DateTime? updatedAt
});




}
/// @nodoc
class _$ProductViewCopyWithImpl<$Res>
    implements $ProductViewCopyWith<$Res> {
  _$ProductViewCopyWithImpl(this._self, this._then);

  final ProductView _self;
  final $Res Function(ProductView) _then;

/// Create a copy of ProductView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? price = null,Object? categoryId = null,Object? categoryName = null,Object? subcategoryId = freezed,Object? subcategoryName = null,Object? sku = freezed,Object? photoPath = freezed,Object? stock = null,Object? minStock = null,Object? active = null,Object? hasSales = null,Object? hpp = freezed,Object? normalPrice = freezed,Object? eventName = freezed,Object? eventEndAt = freezed,Object? updatedAt = freezed,}) {
  return _then(ProductView(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,price: null == price ? _self.price : price // ignore: cast_nullable_to_non_nullable
as int,categoryId: null == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String,categoryName: null == categoryName ? _self.categoryName : categoryName // ignore: cast_nullable_to_non_nullable
as String,subcategoryId: freezed == subcategoryId ? _self.subcategoryId : subcategoryId // ignore: cast_nullable_to_non_nullable
as String?,subcategoryName: null == subcategoryName ? _self.subcategoryName : subcategoryName // ignore: cast_nullable_to_non_nullable
as String,sku: freezed == sku ? _self.sku : sku // ignore: cast_nullable_to_non_nullable
as String?,photoPath: freezed == photoPath ? _self.photoPath : photoPath // ignore: cast_nullable_to_non_nullable
as String?,stock: null == stock ? _self.stock : stock // ignore: cast_nullable_to_non_nullable
as int,minStock: null == minStock ? _self.minStock : minStock // ignore: cast_nullable_to_non_nullable
as int,active: null == active ? _self.active : active // ignore: cast_nullable_to_non_nullable
as bool,hasSales: null == hasSales ? _self.hasSales : hasSales // ignore: cast_nullable_to_non_nullable
as bool,hpp: freezed == hpp ? _self.hpp : hpp // ignore: cast_nullable_to_non_nullable
as int?,normalPrice: freezed == normalPrice ? _self.normalPrice : normalPrice // ignore: cast_nullable_to_non_nullable
as int?,eventName: freezed == eventName ? _self.eventName : eventName // ignore: cast_nullable_to_non_nullable
as String?,eventEndAt: freezed == eventEndAt ? _self.eventEndAt : eventEndAt // ignore: cast_nullable_to_non_nullable
as DateTime?,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [ProductView].
extension ProductViewPatterns on ProductView {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ProductView value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ProductView() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ProductView value)  $default,){
final _that = this;
switch (_that) {
case _ProductView():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ProductView value)?  $default,){
final _that = this;
switch (_that) {
case _ProductView() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  int price,  String categoryId,  String categoryName,  String? subcategoryId,  String subcategoryName,  String? sku,  String? photoPath,  int stock,  int minStock,  bool active,  bool hasSales,  int? hpp,  int? normalPrice,  String? eventName,  DateTime? eventEndAt,  DateTime? updatedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ProductView() when $default != null:
return $default(_that.id,_that.name,_that.price,_that.categoryId,_that.categoryName,_that.subcategoryId,_that.subcategoryName,_that.sku,_that.photoPath,_that.stock,_that.minStock,_that.active,_that.hasSales,_that.hpp,_that.normalPrice,_that.eventName,_that.eventEndAt,_that.updatedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  int price,  String categoryId,  String categoryName,  String? subcategoryId,  String subcategoryName,  String? sku,  String? photoPath,  int stock,  int minStock,  bool active,  bool hasSales,  int? hpp,  int? normalPrice,  String? eventName,  DateTime? eventEndAt,  DateTime? updatedAt)  $default,) {final _that = this;
switch (_that) {
case _ProductView():
return $default(_that.id,_that.name,_that.price,_that.categoryId,_that.categoryName,_that.subcategoryId,_that.subcategoryName,_that.sku,_that.photoPath,_that.stock,_that.minStock,_that.active,_that.hasSales,_that.hpp,_that.normalPrice,_that.eventName,_that.eventEndAt,_that.updatedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  int price,  String categoryId,  String categoryName,  String? subcategoryId,  String subcategoryName,  String? sku,  String? photoPath,  int stock,  int minStock,  bool active,  bool hasSales,  int? hpp,  int? normalPrice,  String? eventName,  DateTime? eventEndAt,  DateTime? updatedAt)?  $default,) {final _that = this;
switch (_that) {
case _ProductView() when $default != null:
return $default(_that.id,_that.name,_that.price,_that.categoryId,_that.categoryName,_that.subcategoryId,_that.subcategoryName,_that.sku,_that.photoPath,_that.stock,_that.minStock,_that.active,_that.hasSales,_that.hpp,_that.normalPrice,_that.eventName,_that.eventEndAt,_that.updatedAt);case _:
  return null;

}
}

}

/// @nodoc


class _ProductView extends ProductView {
  const _ProductView({required this.id, required this.name, required this.price, required this.categoryId, this.categoryName = '', this.subcategoryId, this.subcategoryName = '', this.sku, this.photoPath, this.stock = 0, this.minStock = 0, this.active = true, this.hasSales = false, this.hpp, this.normalPrice, this.eventName, this.eventEndAt, this.updatedAt}): super._();
  

@override final  String id;
@override final  String name;
@override final  int price;
@override final  String categoryId;
@override@JsonKey() final  String categoryName;
/// Opsional; selalu milik [categoryId] (dijaga repository).
@override final  String? subcategoryId;
@override@JsonKey() final  String subcategoryName;
@override final  String? sku;
@override final  String? photoPath;
@override@JsonKey() final  int stock;
@override@JsonKey() final  int minStock;
@override@JsonKey() final  bool active;
/// Produk yang sudah pernah terjual hanya bisa dinonaktifkan, tidak dihapus.
@override@JsonKey() final  bool hasSales;
/// HPP per porsi (cache dari komponen biaya). Null = "HPP belum diatur", bukan 0.
@override final  int? hpp;
/// Hanya terisi saat event harga aktif ([withEventPrice]): [price] lalu berisi harga event.
@override final  int? normalPrice;
@override final  String? eventName;
@override final  DateTime? eventEndAt;
/// Terakhir diubah: edit, ubah stok, terjual, atau void.
@override final  DateTime? updatedAt;

/// Create a copy of ProductView
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ProductViewCopyWith<_ProductView> get copyWith => __$ProductViewCopyWithImpl<_ProductView>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ProductView&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.price, price) || other.price == price)&&(identical(other.categoryId, categoryId) || other.categoryId == categoryId)&&(identical(other.categoryName, categoryName) || other.categoryName == categoryName)&&(identical(other.subcategoryId, subcategoryId) || other.subcategoryId == subcategoryId)&&(identical(other.subcategoryName, subcategoryName) || other.subcategoryName == subcategoryName)&&(identical(other.sku, sku) || other.sku == sku)&&(identical(other.photoPath, photoPath) || other.photoPath == photoPath)&&(identical(other.stock, stock) || other.stock == stock)&&(identical(other.minStock, minStock) || other.minStock == minStock)&&(identical(other.active, active) || other.active == active)&&(identical(other.hasSales, hasSales) || other.hasSales == hasSales)&&(identical(other.hpp, hpp) || other.hpp == hpp)&&(identical(other.normalPrice, normalPrice) || other.normalPrice == normalPrice)&&(identical(other.eventName, eventName) || other.eventName == eventName)&&(identical(other.eventEndAt, eventEndAt) || other.eventEndAt == eventEndAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,name,price,categoryId,categoryName,subcategoryId,subcategoryName,sku,photoPath,stock,minStock,active,hasSales,hpp,normalPrice,eventName,eventEndAt,updatedAt);
}

@override
String toString() {
    return 'ProductView(id: $id, name: $name, price: $price, categoryId: $categoryId, categoryName: $categoryName, subcategoryId: $subcategoryId, subcategoryName: $subcategoryName, sku: $sku, photoPath: $photoPath, stock: $stock, minStock: $minStock, active: $active, hasSales: $hasSales, hpp: $hpp, normalPrice: $normalPrice, eventName: $eventName, eventEndAt: $eventEndAt, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class _$ProductViewCopyWith<$Res> implements $ProductViewCopyWith<$Res> {
  factory _$ProductViewCopyWith(_ProductView value, $Res Function(_ProductView) _then) = __$ProductViewCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, int price, String categoryId, String categoryName, String? subcategoryId, String subcategoryName, String? sku, String? photoPath, int stock, int minStock, bool active, bool hasSales, int? hpp, int? normalPrice, String? eventName, DateTime? eventEndAt, DateTime? updatedAt
});




}
/// @nodoc
class __$ProductViewCopyWithImpl<$Res>
    implements _$ProductViewCopyWith<$Res> {
  __$ProductViewCopyWithImpl(this._self, this._then);

  final _ProductView _self;
  final $Res Function(_ProductView) _then;

/// Create a copy of ProductView
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? price = null,Object? categoryId = null,Object? categoryName = null,Object? subcategoryId = freezed,Object? subcategoryName = null,Object? sku = freezed,Object? photoPath = freezed,Object? stock = null,Object? minStock = null,Object? active = null,Object? hasSales = null,Object? hpp = freezed,Object? normalPrice = freezed,Object? eventName = freezed,Object? eventEndAt = freezed,Object? updatedAt = freezed,}) {
  return _then(_ProductView(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,price: null == price ? _self.price : price // ignore: cast_nullable_to_non_nullable
as int,categoryId: null == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String,categoryName: null == categoryName ? _self.categoryName : categoryName // ignore: cast_nullable_to_non_nullable
as String,subcategoryId: freezed == subcategoryId ? _self.subcategoryId : subcategoryId // ignore: cast_nullable_to_non_nullable
as String?,subcategoryName: null == subcategoryName ? _self.subcategoryName : subcategoryName // ignore: cast_nullable_to_non_nullable
as String,sku: freezed == sku ? _self.sku : sku // ignore: cast_nullable_to_non_nullable
as String?,photoPath: freezed == photoPath ? _self.photoPath : photoPath // ignore: cast_nullable_to_non_nullable
as String?,stock: null == stock ? _self.stock : stock // ignore: cast_nullable_to_non_nullable
as int,minStock: null == minStock ? _self.minStock : minStock // ignore: cast_nullable_to_non_nullable
as int,active: null == active ? _self.active : active // ignore: cast_nullable_to_non_nullable
as bool,hasSales: null == hasSales ? _self.hasSales : hasSales // ignore: cast_nullable_to_non_nullable
as bool,hpp: freezed == hpp ? _self.hpp : hpp // ignore: cast_nullable_to_non_nullable
as int?,normalPrice: freezed == normalPrice ? _self.normalPrice : normalPrice // ignore: cast_nullable_to_non_nullable
as int?,eventName: freezed == eventName ? _self.eventName : eventName // ignore: cast_nullable_to_non_nullable
as String?,eventEndAt: freezed == eventEndAt ? _self.eventEndAt : eventEndAt // ignore: cast_nullable_to_non_nullable
as DateTime?,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

/// @nodoc
mixin _$CartItem {

 String get productId; String get name; int get price; int get qty; int get stock;/// Harga normal saat harga event dipakai; null = harga normal.
 int? get normalPrice;/// Ditandai saat checkout ditolak karena stok tidak cukup.
 bool get outOfStock;
/// Create a copy of CartItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CartItemCopyWith<CartItem> get copyWith => _$CartItemCopyWithImpl<CartItem>(this as CartItem, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CartItem;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CartItem&&(identical(other.productId, _this.productId) || other.productId == _this.productId)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.price, _this.price) || other.price == _this.price)&&(identical(other.qty, _this.qty) || other.qty == _this.qty)&&(identical(other.stock, _this.stock) || other.stock == _this.stock)&&(identical(other.normalPrice, _this.normalPrice) || other.normalPrice == _this.normalPrice)&&(identical(other.outOfStock, _this.outOfStock) || other.outOfStock == _this.outOfStock));
}


@override
int get hashCode {
  final _this = this as CartItem;
  return Object.hash(runtimeType,_this.productId,_this.name,_this.price,_this.qty,_this.stock,_this.normalPrice,_this.outOfStock);
}

@override
String toString() {
  final _this = this as CartItem;
  return 'CartItem(productId: ${_this.productId}, name: ${_this.name}, price: ${_this.price}, qty: ${_this.qty}, stock: ${_this.stock}, normalPrice: ${_this.normalPrice}, outOfStock: ${_this.outOfStock})';
}


}

/// @nodoc
abstract mixin class $CartItemCopyWith<$Res>  {
  factory $CartItemCopyWith(CartItem value, $Res Function(CartItem) _then) = _$CartItemCopyWithImpl;
@useResult
$Res call({
 String productId, String name, int price, int qty, int stock, int? normalPrice, bool outOfStock
});




}
/// @nodoc
class _$CartItemCopyWithImpl<$Res>
    implements $CartItemCopyWith<$Res> {
  _$CartItemCopyWithImpl(this._self, this._then);

  final CartItem _self;
  final $Res Function(CartItem) _then;

/// Create a copy of CartItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? productId = null,Object? name = null,Object? price = null,Object? qty = null,Object? stock = null,Object? normalPrice = freezed,Object? outOfStock = null,}) {
  return _then(CartItem(
productId: null == productId ? _self.productId : productId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,price: null == price ? _self.price : price // ignore: cast_nullable_to_non_nullable
as int,qty: null == qty ? _self.qty : qty // ignore: cast_nullable_to_non_nullable
as int,stock: null == stock ? _self.stock : stock // ignore: cast_nullable_to_non_nullable
as int,normalPrice: freezed == normalPrice ? _self.normalPrice : normalPrice // ignore: cast_nullable_to_non_nullable
as int?,outOfStock: null == outOfStock ? _self.outOfStock : outOfStock // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [CartItem].
extension CartItemPatterns on CartItem {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CartItem value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CartItem() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CartItem value)  $default,){
final _that = this;
switch (_that) {
case _CartItem():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CartItem value)?  $default,){
final _that = this;
switch (_that) {
case _CartItem() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String productId,  String name,  int price,  int qty,  int stock,  int? normalPrice,  bool outOfStock)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CartItem() when $default != null:
return $default(_that.productId,_that.name,_that.price,_that.qty,_that.stock,_that.normalPrice,_that.outOfStock);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String productId,  String name,  int price,  int qty,  int stock,  int? normalPrice,  bool outOfStock)  $default,) {final _that = this;
switch (_that) {
case _CartItem():
return $default(_that.productId,_that.name,_that.price,_that.qty,_that.stock,_that.normalPrice,_that.outOfStock);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String productId,  String name,  int price,  int qty,  int stock,  int? normalPrice,  bool outOfStock)?  $default,) {final _that = this;
switch (_that) {
case _CartItem() when $default != null:
return $default(_that.productId,_that.name,_that.price,_that.qty,_that.stock,_that.normalPrice,_that.outOfStock);case _:
  return null;

}
}

}

/// @nodoc


class _CartItem extends CartItem {
  const _CartItem({required this.productId, required this.name, required this.price, required this.qty, required this.stock, this.normalPrice, this.outOfStock = false}): super._();
  

@override final  String productId;
@override final  String name;
@override final  int price;
@override final  int qty;
@override final  int stock;
/// Harga normal saat harga event dipakai; null = harga normal.
@override final  int? normalPrice;
/// Ditandai saat checkout ditolak karena stok tidak cukup.
@override@JsonKey() final  bool outOfStock;

/// Create a copy of CartItem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CartItemCopyWith<_CartItem> get copyWith => __$CartItemCopyWithImpl<_CartItem>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CartItem&&(identical(other.productId, productId) || other.productId == productId)&&(identical(other.name, name) || other.name == name)&&(identical(other.price, price) || other.price == price)&&(identical(other.qty, qty) || other.qty == qty)&&(identical(other.stock, stock) || other.stock == stock)&&(identical(other.normalPrice, normalPrice) || other.normalPrice == normalPrice)&&(identical(other.outOfStock, outOfStock) || other.outOfStock == outOfStock));
}


@override
int get hashCode {
    return Object.hash(runtimeType,productId,name,price,qty,stock,normalPrice,outOfStock);
}

@override
String toString() {
    return 'CartItem(productId: $productId, name: $name, price: $price, qty: $qty, stock: $stock, normalPrice: $normalPrice, outOfStock: $outOfStock)';
}


}

/// @nodoc
abstract mixin class _$CartItemCopyWith<$Res> implements $CartItemCopyWith<$Res> {
  factory _$CartItemCopyWith(_CartItem value, $Res Function(_CartItem) _then) = __$CartItemCopyWithImpl;
@override @useResult
$Res call({
 String productId, String name, int price, int qty, int stock, int? normalPrice, bool outOfStock
});




}
/// @nodoc
class __$CartItemCopyWithImpl<$Res>
    implements _$CartItemCopyWith<$Res> {
  __$CartItemCopyWithImpl(this._self, this._then);

  final _CartItem _self;
  final $Res Function(_CartItem) _then;

/// Create a copy of CartItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? productId = null,Object? name = null,Object? price = null,Object? qty = null,Object? stock = null,Object? normalPrice = freezed,Object? outOfStock = null,}) {
  return _then(_CartItem(
productId: null == productId ? _self.productId : productId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,price: null == price ? _self.price : price // ignore: cast_nullable_to_non_nullable
as int,qty: null == qty ? _self.qty : qty // ignore: cast_nullable_to_non_nullable
as int,stock: null == stock ? _self.stock : stock // ignore: cast_nullable_to_non_nullable
as int,normalPrice: freezed == normalPrice ? _self.normalPrice : normalPrice // ignore: cast_nullable_to_non_nullable
as int?,outOfStock: null == outOfStock ? _self.outOfStock : outOfStock // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc
mixin _$Cart {

 List<CartItem> get items; TaxSettings get tax; String get orderType;/// Ongkir delivery yang ditagih ke pelanggan: masuk total dan struk, tidak kena pajak.
/// Wajib diisi (boleh 0) untuk pesanan delivery. Null = belum diisi.
 int? get deliveryFee; String? get deliveryCourier;/// Memotong [subtotal] sebelum pajak; ongkir tidak ikut dipotong.
 Discount? get discount;
/// Create a copy of Cart
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CartCopyWith<Cart> get copyWith => _$CartCopyWithImpl<Cart>(this as Cart, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as Cart;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Cart&&const DeepCollectionEquality().equals(other.items, _this.items)&&(identical(other.tax, _this.tax) || other.tax == _this.tax)&&(identical(other.orderType, _this.orderType) || other.orderType == _this.orderType)&&(identical(other.deliveryFee, _this.deliveryFee) || other.deliveryFee == _this.deliveryFee)&&(identical(other.deliveryCourier, _this.deliveryCourier) || other.deliveryCourier == _this.deliveryCourier)&&(identical(other.discount, _this.discount) || other.discount == _this.discount));
}


@override
int get hashCode {
  final _this = this as Cart;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.items),_this.tax,_this.orderType,_this.deliveryFee,_this.deliveryCourier,_this.discount);
}

@override
String toString() {
  final _this = this as Cart;
  return 'Cart(items: ${_this.items}, tax: ${_this.tax}, orderType: ${_this.orderType}, deliveryFee: ${_this.deliveryFee}, deliveryCourier: ${_this.deliveryCourier}, discount: ${_this.discount})';
}


}

/// @nodoc
abstract mixin class $CartCopyWith<$Res>  {
  factory $CartCopyWith(Cart value, $Res Function(Cart) _then) = _$CartCopyWithImpl;
@useResult
$Res call({
 List<CartItem> items, TaxSettings tax, String orderType, int? deliveryFee, String? deliveryCourier, Discount? discount
});


$TaxSettingsCopyWith<$Res> get tax;

}
/// @nodoc
class _$CartCopyWithImpl<$Res>
    implements $CartCopyWith<$Res> {
  _$CartCopyWithImpl(this._self, this._then);

  final Cart _self;
  final $Res Function(Cart) _then;

/// Create a copy of Cart
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? items = null,Object? tax = null,Object? orderType = null,Object? deliveryFee = freezed,Object? deliveryCourier = freezed,Object? discount = freezed,}) {
  return _then(Cart(
items: null == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as List<CartItem>,tax: null == tax ? _self.tax : tax // ignore: cast_nullable_to_non_nullable
as TaxSettings,orderType: null == orderType ? _self.orderType : orderType // ignore: cast_nullable_to_non_nullable
as String,deliveryFee: freezed == deliveryFee ? _self.deliveryFee : deliveryFee // ignore: cast_nullable_to_non_nullable
as int?,deliveryCourier: freezed == deliveryCourier ? _self.deliveryCourier : deliveryCourier // ignore: cast_nullable_to_non_nullable
as String?,discount: freezed == discount ? _self.discount : discount // ignore: cast_nullable_to_non_nullable
as Discount?,
  ));
}
/// Create a copy of Cart
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TaxSettingsCopyWith<$Res> get tax {
  
  return $TaxSettingsCopyWith<$Res>(_self.tax, (value) {
    return _then(_self.copyWith(tax: value));
  });
}
}


/// Adds pattern-matching-related methods to [Cart].
extension CartPatterns on Cart {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Cart value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Cart() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Cart value)  $default,){
final _that = this;
switch (_that) {
case _Cart():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Cart value)?  $default,){
final _that = this;
switch (_that) {
case _Cart() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<CartItem> items,  TaxSettings tax,  String orderType,  int? deliveryFee,  String? deliveryCourier,  Discount? discount)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Cart() when $default != null:
return $default(_that.items,_that.tax,_that.orderType,_that.deliveryFee,_that.deliveryCourier,_that.discount);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<CartItem> items,  TaxSettings tax,  String orderType,  int? deliveryFee,  String? deliveryCourier,  Discount? discount)  $default,) {final _that = this;
switch (_that) {
case _Cart():
return $default(_that.items,_that.tax,_that.orderType,_that.deliveryFee,_that.deliveryCourier,_that.discount);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<CartItem> items,  TaxSettings tax,  String orderType,  int? deliveryFee,  String? deliveryCourier,  Discount? discount)?  $default,) {final _that = this;
switch (_that) {
case _Cart() when $default != null:
return $default(_that.items,_that.tax,_that.orderType,_that.deliveryFee,_that.deliveryCourier,_that.discount);case _:
  return null;

}
}

}

/// @nodoc


class _Cart extends Cart {
  const _Cart({ List<CartItem> items = const <CartItem>[], this.tax = const TaxSettings(), this.orderType = 'Dine in', this.deliveryFee, this.deliveryCourier, this.discount}): _items = items,super._();
  

 final  List<CartItem> _items;
@override@JsonKey() List<CartItem> get items {
  if (_items is EqualUnmodifiableListView) return _items;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_items);
}

@override@JsonKey() final  TaxSettings tax;
@override@JsonKey() final  String orderType;
/// Ongkir delivery yang ditagih ke pelanggan: masuk total dan struk, tidak kena pajak.
/// Wajib diisi (boleh 0) untuk pesanan delivery. Null = belum diisi.
@override final  int? deliveryFee;
@override final  String? deliveryCourier;
/// Memotong [subtotal] sebelum pajak; ongkir tidak ikut dipotong.
@override final  Discount? discount;

/// Create a copy of Cart
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CartCopyWith<_Cart> get copyWith => __$CartCopyWithImpl<_Cart>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Cart&&const DeepCollectionEquality().equals(other.items, _items)&&(identical(other.tax, tax) || other.tax == tax)&&(identical(other.orderType, orderType) || other.orderType == orderType)&&(identical(other.deliveryFee, deliveryFee) || other.deliveryFee == deliveryFee)&&(identical(other.deliveryCourier, deliveryCourier) || other.deliveryCourier == deliveryCourier)&&(identical(other.discount, discount) || other.discount == discount));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_items),tax,orderType,deliveryFee,deliveryCourier,discount);
}

@override
String toString() {
    return 'Cart(items: $items, tax: $tax, orderType: $orderType, deliveryFee: $deliveryFee, deliveryCourier: $deliveryCourier, discount: $discount)';
}


}

/// @nodoc
abstract mixin class _$CartCopyWith<$Res> implements $CartCopyWith<$Res> {
  factory _$CartCopyWith(_Cart value, $Res Function(_Cart) _then) = __$CartCopyWithImpl;
@override @useResult
$Res call({
 List<CartItem> items, TaxSettings tax, String orderType, int? deliveryFee, String? deliveryCourier, Discount? discount
});


@override $TaxSettingsCopyWith<$Res> get tax;

}
/// @nodoc
class __$CartCopyWithImpl<$Res>
    implements _$CartCopyWith<$Res> {
  __$CartCopyWithImpl(this._self, this._then);

  final _Cart _self;
  final $Res Function(_Cart) _then;

/// Create a copy of Cart
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? items = null,Object? tax = null,Object? orderType = null,Object? deliveryFee = freezed,Object? deliveryCourier = freezed,Object? discount = freezed,}) {
  return _then(_Cart(
items: null == items ? _self._items : items // ignore: cast_nullable_to_non_nullable
as List<CartItem>,tax: null == tax ? _self.tax : tax // ignore: cast_nullable_to_non_nullable
as TaxSettings,orderType: null == orderType ? _self.orderType : orderType // ignore: cast_nullable_to_non_nullable
as String,deliveryFee: freezed == deliveryFee ? _self.deliveryFee : deliveryFee // ignore: cast_nullable_to_non_nullable
as int?,deliveryCourier: freezed == deliveryCourier ? _self.deliveryCourier : deliveryCourier // ignore: cast_nullable_to_non_nullable
as String?,discount: freezed == discount ? _self.discount : discount // ignore: cast_nullable_to_non_nullable
as Discount?,
  ));
}

/// Create a copy of Cart
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TaxSettingsCopyWith<$Res> get tax {
  
  return $TaxSettingsCopyWith<$Res>(_self.tax, (value) {
    return _then(_self.copyWith(tax: value));
  });
}
}

/// @nodoc
mixin _$TransactionItemView {

 String get productId; String get name; int get price; int get qty;/// Snapshot HPP saat checkout; null bila produk belum punya HPP waktu itu.
 int? get hpp;/// Snapshot harga normal bila [price] adalah harga event; null = tanpa event.
 int? get normalPrice;
/// Create a copy of TransactionItemView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TransactionItemViewCopyWith<TransactionItemView> get copyWith => _$TransactionItemViewCopyWithImpl<TransactionItemView>(this as TransactionItemView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as TransactionItemView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TransactionItemView&&(identical(other.productId, _this.productId) || other.productId == _this.productId)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.price, _this.price) || other.price == _this.price)&&(identical(other.qty, _this.qty) || other.qty == _this.qty)&&(identical(other.hpp, _this.hpp) || other.hpp == _this.hpp)&&(identical(other.normalPrice, _this.normalPrice) || other.normalPrice == _this.normalPrice));
}


@override
int get hashCode {
  final _this = this as TransactionItemView;
  return Object.hash(runtimeType,_this.productId,_this.name,_this.price,_this.qty,_this.hpp,_this.normalPrice);
}

@override
String toString() {
  final _this = this as TransactionItemView;
  return 'TransactionItemView(productId: ${_this.productId}, name: ${_this.name}, price: ${_this.price}, qty: ${_this.qty}, hpp: ${_this.hpp}, normalPrice: ${_this.normalPrice})';
}


}

/// @nodoc
abstract mixin class $TransactionItemViewCopyWith<$Res>  {
  factory $TransactionItemViewCopyWith(TransactionItemView value, $Res Function(TransactionItemView) _then) = _$TransactionItemViewCopyWithImpl;
@useResult
$Res call({
 String productId, String name, int price, int qty, int? hpp, int? normalPrice
});




}
/// @nodoc
class _$TransactionItemViewCopyWithImpl<$Res>
    implements $TransactionItemViewCopyWith<$Res> {
  _$TransactionItemViewCopyWithImpl(this._self, this._then);

  final TransactionItemView _self;
  final $Res Function(TransactionItemView) _then;

/// Create a copy of TransactionItemView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? productId = null,Object? name = null,Object? price = null,Object? qty = null,Object? hpp = freezed,Object? normalPrice = freezed,}) {
  return _then(TransactionItemView(
productId: null == productId ? _self.productId : productId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,price: null == price ? _self.price : price // ignore: cast_nullable_to_non_nullable
as int,qty: null == qty ? _self.qty : qty // ignore: cast_nullable_to_non_nullable
as int,hpp: freezed == hpp ? _self.hpp : hpp // ignore: cast_nullable_to_non_nullable
as int?,normalPrice: freezed == normalPrice ? _self.normalPrice : normalPrice // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [TransactionItemView].
extension TransactionItemViewPatterns on TransactionItemView {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TransactionItemView value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TransactionItemView() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TransactionItemView value)  $default,){
final _that = this;
switch (_that) {
case _TransactionItemView():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TransactionItemView value)?  $default,){
final _that = this;
switch (_that) {
case _TransactionItemView() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String productId,  String name,  int price,  int qty,  int? hpp,  int? normalPrice)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TransactionItemView() when $default != null:
return $default(_that.productId,_that.name,_that.price,_that.qty,_that.hpp,_that.normalPrice);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String productId,  String name,  int price,  int qty,  int? hpp,  int? normalPrice)  $default,) {final _that = this;
switch (_that) {
case _TransactionItemView():
return $default(_that.productId,_that.name,_that.price,_that.qty,_that.hpp,_that.normalPrice);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String productId,  String name,  int price,  int qty,  int? hpp,  int? normalPrice)?  $default,) {final _that = this;
switch (_that) {
case _TransactionItemView() when $default != null:
return $default(_that.productId,_that.name,_that.price,_that.qty,_that.hpp,_that.normalPrice);case _:
  return null;

}
}

}

/// @nodoc


class _TransactionItemView extends TransactionItemView {
  const _TransactionItemView({required this.productId, required this.name, required this.price, required this.qty, this.hpp, this.normalPrice}): super._();
  

@override final  String productId;
@override final  String name;
@override final  int price;
@override final  int qty;
/// Snapshot HPP saat checkout; null bila produk belum punya HPP waktu itu.
@override final  int? hpp;
/// Snapshot harga normal bila [price] adalah harga event; null = tanpa event.
@override final  int? normalPrice;

/// Create a copy of TransactionItemView
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TransactionItemViewCopyWith<_TransactionItemView> get copyWith => __$TransactionItemViewCopyWithImpl<_TransactionItemView>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TransactionItemView&&(identical(other.productId, productId) || other.productId == productId)&&(identical(other.name, name) || other.name == name)&&(identical(other.price, price) || other.price == price)&&(identical(other.qty, qty) || other.qty == qty)&&(identical(other.hpp, hpp) || other.hpp == hpp)&&(identical(other.normalPrice, normalPrice) || other.normalPrice == normalPrice));
}


@override
int get hashCode {
    return Object.hash(runtimeType,productId,name,price,qty,hpp,normalPrice);
}

@override
String toString() {
    return 'TransactionItemView(productId: $productId, name: $name, price: $price, qty: $qty, hpp: $hpp, normalPrice: $normalPrice)';
}


}

/// @nodoc
abstract mixin class _$TransactionItemViewCopyWith<$Res> implements $TransactionItemViewCopyWith<$Res> {
  factory _$TransactionItemViewCopyWith(_TransactionItemView value, $Res Function(_TransactionItemView) _then) = __$TransactionItemViewCopyWithImpl;
@override @useResult
$Res call({
 String productId, String name, int price, int qty, int? hpp, int? normalPrice
});




}
/// @nodoc
class __$TransactionItemViewCopyWithImpl<$Res>
    implements _$TransactionItemViewCopyWith<$Res> {
  __$TransactionItemViewCopyWithImpl(this._self, this._then);

  final _TransactionItemView _self;
  final $Res Function(_TransactionItemView) _then;

/// Create a copy of TransactionItemView
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? productId = null,Object? name = null,Object? price = null,Object? qty = null,Object? hpp = freezed,Object? normalPrice = freezed,}) {
  return _then(_TransactionItemView(
productId: null == productId ? _self.productId : productId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,price: null == price ? _self.price : price // ignore: cast_nullable_to_non_nullable
as int,qty: null == qty ? _self.qty : qty // ignore: cast_nullable_to_non_nullable
as int,hpp: freezed == hpp ? _self.hpp : hpp // ignore: cast_nullable_to_non_nullable
as int?,normalPrice: freezed == normalPrice ? _self.normalPrice : normalPrice // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

/// @nodoc
mixin _$TransactionView {

 String get id; String get receiptNo; DateTime get createdAt; PaymentMethod get method; String get orderType; List<TransactionItemView> get items; int get subtotal; String get taxName; int get taxRateBp; bool get taxInclusive; int get taxAmount; int get total; int get received; TransactionStatus get status; String? get voidReason; int? get deliveryFee; String? get deliveryCourier;/// True bila [deliveryFee] ikut dalam [total]. Order lama (ongkir hanya dicatat) false.
 bool get deliveryFeeCharged;/// Diskon dalam rupiah dari [subtotal], sebelum pajak.
 int get discount;
/// Create a copy of TransactionView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TransactionViewCopyWith<TransactionView> get copyWith => _$TransactionViewCopyWithImpl<TransactionView>(this as TransactionView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as TransactionView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TransactionView&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.receiptNo, _this.receiptNo) || other.receiptNo == _this.receiptNo)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.method, _this.method) || other.method == _this.method)&&(identical(other.orderType, _this.orderType) || other.orderType == _this.orderType)&&const DeepCollectionEquality().equals(other.items, _this.items)&&(identical(other.subtotal, _this.subtotal) || other.subtotal == _this.subtotal)&&(identical(other.taxName, _this.taxName) || other.taxName == _this.taxName)&&(identical(other.taxRateBp, _this.taxRateBp) || other.taxRateBp == _this.taxRateBp)&&(identical(other.taxInclusive, _this.taxInclusive) || other.taxInclusive == _this.taxInclusive)&&(identical(other.taxAmount, _this.taxAmount) || other.taxAmount == _this.taxAmount)&&(identical(other.total, _this.total) || other.total == _this.total)&&(identical(other.received, _this.received) || other.received == _this.received)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.voidReason, _this.voidReason) || other.voidReason == _this.voidReason)&&(identical(other.deliveryFee, _this.deliveryFee) || other.deliveryFee == _this.deliveryFee)&&(identical(other.deliveryCourier, _this.deliveryCourier) || other.deliveryCourier == _this.deliveryCourier)&&(identical(other.deliveryFeeCharged, _this.deliveryFeeCharged) || other.deliveryFeeCharged == _this.deliveryFeeCharged)&&(identical(other.discount, _this.discount) || other.discount == _this.discount));
}


@override
int get hashCode {
  final _this = this as TransactionView;
  return Object.hashAll([runtimeType,_this.id,_this.receiptNo,_this.createdAt,_this.method,_this.orderType,const DeepCollectionEquality().hash(_this.items),_this.subtotal,_this.taxName,_this.taxRateBp,_this.taxInclusive,_this.taxAmount,_this.total,_this.received,_this.status,_this.voidReason,_this.deliveryFee,_this.deliveryCourier,_this.deliveryFeeCharged,_this.discount]);
}

@override
String toString() {
  final _this = this as TransactionView;
  return 'TransactionView(id: ${_this.id}, receiptNo: ${_this.receiptNo}, createdAt: ${_this.createdAt}, method: ${_this.method}, orderType: ${_this.orderType}, items: ${_this.items}, subtotal: ${_this.subtotal}, taxName: ${_this.taxName}, taxRateBp: ${_this.taxRateBp}, taxInclusive: ${_this.taxInclusive}, taxAmount: ${_this.taxAmount}, total: ${_this.total}, received: ${_this.received}, status: ${_this.status}, voidReason: ${_this.voidReason}, deliveryFee: ${_this.deliveryFee}, deliveryCourier: ${_this.deliveryCourier}, deliveryFeeCharged: ${_this.deliveryFeeCharged}, discount: ${_this.discount})';
}


}

/// @nodoc
abstract mixin class $TransactionViewCopyWith<$Res>  {
  factory $TransactionViewCopyWith(TransactionView value, $Res Function(TransactionView) _then) = _$TransactionViewCopyWithImpl;
@useResult
$Res call({
 String id, String receiptNo, DateTime createdAt, PaymentMethod method, String orderType, List<TransactionItemView> items, int subtotal, String taxName, int taxRateBp, bool taxInclusive, int taxAmount, int total, int received, TransactionStatus status, String? voidReason, int? deliveryFee, String? deliveryCourier, bool deliveryFeeCharged, int discount
});




}
/// @nodoc
class _$TransactionViewCopyWithImpl<$Res>
    implements $TransactionViewCopyWith<$Res> {
  _$TransactionViewCopyWithImpl(this._self, this._then);

  final TransactionView _self;
  final $Res Function(TransactionView) _then;

/// Create a copy of TransactionView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? receiptNo = null,Object? createdAt = null,Object? method = null,Object? orderType = null,Object? items = null,Object? subtotal = null,Object? taxName = null,Object? taxRateBp = null,Object? taxInclusive = null,Object? taxAmount = null,Object? total = null,Object? received = null,Object? status = null,Object? voidReason = freezed,Object? deliveryFee = freezed,Object? deliveryCourier = freezed,Object? deliveryFeeCharged = null,Object? discount = null,}) {
  return _then(TransactionView(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,receiptNo: null == receiptNo ? _self.receiptNo : receiptNo // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,method: null == method ? _self.method : method // ignore: cast_nullable_to_non_nullable
as PaymentMethod,orderType: null == orderType ? _self.orderType : orderType // ignore: cast_nullable_to_non_nullable
as String,items: null == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as List<TransactionItemView>,subtotal: null == subtotal ? _self.subtotal : subtotal // ignore: cast_nullable_to_non_nullable
as int,taxName: null == taxName ? _self.taxName : taxName // ignore: cast_nullable_to_non_nullable
as String,taxRateBp: null == taxRateBp ? _self.taxRateBp : taxRateBp // ignore: cast_nullable_to_non_nullable
as int,taxInclusive: null == taxInclusive ? _self.taxInclusive : taxInclusive // ignore: cast_nullable_to_non_nullable
as bool,taxAmount: null == taxAmount ? _self.taxAmount : taxAmount // ignore: cast_nullable_to_non_nullable
as int,total: null == total ? _self.total : total // ignore: cast_nullable_to_non_nullable
as int,received: null == received ? _self.received : received // ignore: cast_nullable_to_non_nullable
as int,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as TransactionStatus,voidReason: freezed == voidReason ? _self.voidReason : voidReason // ignore: cast_nullable_to_non_nullable
as String?,deliveryFee: freezed == deliveryFee ? _self.deliveryFee : deliveryFee // ignore: cast_nullable_to_non_nullable
as int?,deliveryCourier: freezed == deliveryCourier ? _self.deliveryCourier : deliveryCourier // ignore: cast_nullable_to_non_nullable
as String?,deliveryFeeCharged: null == deliveryFeeCharged ? _self.deliveryFeeCharged : deliveryFeeCharged // ignore: cast_nullable_to_non_nullable
as bool,discount: null == discount ? _self.discount : discount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [TransactionView].
extension TransactionViewPatterns on TransactionView {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TransactionView value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TransactionView() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TransactionView value)  $default,){
final _that = this;
switch (_that) {
case _TransactionView():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TransactionView value)?  $default,){
final _that = this;
switch (_that) {
case _TransactionView() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String receiptNo,  DateTime createdAt,  PaymentMethod method,  String orderType,  List<TransactionItemView> items,  int subtotal,  String taxName,  int taxRateBp,  bool taxInclusive,  int taxAmount,  int total,  int received,  TransactionStatus status,  String? voidReason,  int? deliveryFee,  String? deliveryCourier,  bool deliveryFeeCharged,  int discount)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TransactionView() when $default != null:
return $default(_that.id,_that.receiptNo,_that.createdAt,_that.method,_that.orderType,_that.items,_that.subtotal,_that.taxName,_that.taxRateBp,_that.taxInclusive,_that.taxAmount,_that.total,_that.received,_that.status,_that.voidReason,_that.deliveryFee,_that.deliveryCourier,_that.deliveryFeeCharged,_that.discount);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String receiptNo,  DateTime createdAt,  PaymentMethod method,  String orderType,  List<TransactionItemView> items,  int subtotal,  String taxName,  int taxRateBp,  bool taxInclusive,  int taxAmount,  int total,  int received,  TransactionStatus status,  String? voidReason,  int? deliveryFee,  String? deliveryCourier,  bool deliveryFeeCharged,  int discount)  $default,) {final _that = this;
switch (_that) {
case _TransactionView():
return $default(_that.id,_that.receiptNo,_that.createdAt,_that.method,_that.orderType,_that.items,_that.subtotal,_that.taxName,_that.taxRateBp,_that.taxInclusive,_that.taxAmount,_that.total,_that.received,_that.status,_that.voidReason,_that.deliveryFee,_that.deliveryCourier,_that.deliveryFeeCharged,_that.discount);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String receiptNo,  DateTime createdAt,  PaymentMethod method,  String orderType,  List<TransactionItemView> items,  int subtotal,  String taxName,  int taxRateBp,  bool taxInclusive,  int taxAmount,  int total,  int received,  TransactionStatus status,  String? voidReason,  int? deliveryFee,  String? deliveryCourier,  bool deliveryFeeCharged,  int discount)?  $default,) {final _that = this;
switch (_that) {
case _TransactionView() when $default != null:
return $default(_that.id,_that.receiptNo,_that.createdAt,_that.method,_that.orderType,_that.items,_that.subtotal,_that.taxName,_that.taxRateBp,_that.taxInclusive,_that.taxAmount,_that.total,_that.received,_that.status,_that.voidReason,_that.deliveryFee,_that.deliveryCourier,_that.deliveryFeeCharged,_that.discount);case _:
  return null;

}
}

}

/// @nodoc


class _TransactionView extends TransactionView {
  const _TransactionView({required this.id, required this.receiptNo, required this.createdAt, required this.method, required this.orderType, required  List<TransactionItemView> items, required this.subtotal, required this.taxName, required this.taxRateBp, required this.taxInclusive, required this.taxAmount, required this.total, required this.received, this.status = TransactionStatus.completed, this.voidReason, this.deliveryFee, this.deliveryCourier, this.deliveryFeeCharged = false, this.discount = 0}): _items = items,super._();
  

@override final  String id;
@override final  String receiptNo;
@override final  DateTime createdAt;
@override final  PaymentMethod method;
@override final  String orderType;
 final  List<TransactionItemView> _items;
@override List<TransactionItemView> get items {
  if (_items is EqualUnmodifiableListView) return _items;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_items);
}

@override final  int subtotal;
@override final  String taxName;
@override final  int taxRateBp;
@override final  bool taxInclusive;
@override final  int taxAmount;
@override final  int total;
@override final  int received;
@override@JsonKey() final  TransactionStatus status;
@override final  String? voidReason;
@override final  int? deliveryFee;
@override final  String? deliveryCourier;
/// True bila [deliveryFee] ikut dalam [total]. Order lama (ongkir hanya dicatat) false.
@override@JsonKey() final  bool deliveryFeeCharged;
/// Diskon dalam rupiah dari [subtotal], sebelum pajak.
@override@JsonKey() final  int discount;

/// Create a copy of TransactionView
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TransactionViewCopyWith<_TransactionView> get copyWith => __$TransactionViewCopyWithImpl<_TransactionView>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TransactionView&&(identical(other.id, id) || other.id == id)&&(identical(other.receiptNo, receiptNo) || other.receiptNo == receiptNo)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.method, method) || other.method == method)&&(identical(other.orderType, orderType) || other.orderType == orderType)&&const DeepCollectionEquality().equals(other.items, _items)&&(identical(other.subtotal, subtotal) || other.subtotal == subtotal)&&(identical(other.taxName, taxName) || other.taxName == taxName)&&(identical(other.taxRateBp, taxRateBp) || other.taxRateBp == taxRateBp)&&(identical(other.taxInclusive, taxInclusive) || other.taxInclusive == taxInclusive)&&(identical(other.taxAmount, taxAmount) || other.taxAmount == taxAmount)&&(identical(other.total, total) || other.total == total)&&(identical(other.received, received) || other.received == received)&&(identical(other.status, status) || other.status == status)&&(identical(other.voidReason, voidReason) || other.voidReason == voidReason)&&(identical(other.deliveryFee, deliveryFee) || other.deliveryFee == deliveryFee)&&(identical(other.deliveryCourier, deliveryCourier) || other.deliveryCourier == deliveryCourier)&&(identical(other.deliveryFeeCharged, deliveryFeeCharged) || other.deliveryFeeCharged == deliveryFeeCharged)&&(identical(other.discount, discount) || other.discount == discount));
}


@override
int get hashCode {
    return Object.hashAll([runtimeType,id,receiptNo,createdAt,method,orderType,const DeepCollectionEquality().hash(_items),subtotal,taxName,taxRateBp,taxInclusive,taxAmount,total,received,status,voidReason,deliveryFee,deliveryCourier,deliveryFeeCharged,discount]);
}

@override
String toString() {
    return 'TransactionView(id: $id, receiptNo: $receiptNo, createdAt: $createdAt, method: $method, orderType: $orderType, items: $items, subtotal: $subtotal, taxName: $taxName, taxRateBp: $taxRateBp, taxInclusive: $taxInclusive, taxAmount: $taxAmount, total: $total, received: $received, status: $status, voidReason: $voidReason, deliveryFee: $deliveryFee, deliveryCourier: $deliveryCourier, deliveryFeeCharged: $deliveryFeeCharged, discount: $discount)';
}


}

/// @nodoc
abstract mixin class _$TransactionViewCopyWith<$Res> implements $TransactionViewCopyWith<$Res> {
  factory _$TransactionViewCopyWith(_TransactionView value, $Res Function(_TransactionView) _then) = __$TransactionViewCopyWithImpl;
@override @useResult
$Res call({
 String id, String receiptNo, DateTime createdAt, PaymentMethod method, String orderType, List<TransactionItemView> items, int subtotal, String taxName, int taxRateBp, bool taxInclusive, int taxAmount, int total, int received, TransactionStatus status, String? voidReason, int? deliveryFee, String? deliveryCourier, bool deliveryFeeCharged, int discount
});




}
/// @nodoc
class __$TransactionViewCopyWithImpl<$Res>
    implements _$TransactionViewCopyWith<$Res> {
  __$TransactionViewCopyWithImpl(this._self, this._then);

  final _TransactionView _self;
  final $Res Function(_TransactionView) _then;

/// Create a copy of TransactionView
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? receiptNo = null,Object? createdAt = null,Object? method = null,Object? orderType = null,Object? items = null,Object? subtotal = null,Object? taxName = null,Object? taxRateBp = null,Object? taxInclusive = null,Object? taxAmount = null,Object? total = null,Object? received = null,Object? status = null,Object? voidReason = freezed,Object? deliveryFee = freezed,Object? deliveryCourier = freezed,Object? deliveryFeeCharged = null,Object? discount = null,}) {
  return _then(_TransactionView(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,receiptNo: null == receiptNo ? _self.receiptNo : receiptNo // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,method: null == method ? _self.method : method // ignore: cast_nullable_to_non_nullable
as PaymentMethod,orderType: null == orderType ? _self.orderType : orderType // ignore: cast_nullable_to_non_nullable
as String,items: null == items ? _self._items : items // ignore: cast_nullable_to_non_nullable
as List<TransactionItemView>,subtotal: null == subtotal ? _self.subtotal : subtotal // ignore: cast_nullable_to_non_nullable
as int,taxName: null == taxName ? _self.taxName : taxName // ignore: cast_nullable_to_non_nullable
as String,taxRateBp: null == taxRateBp ? _self.taxRateBp : taxRateBp // ignore: cast_nullable_to_non_nullable
as int,taxInclusive: null == taxInclusive ? _self.taxInclusive : taxInclusive // ignore: cast_nullable_to_non_nullable
as bool,taxAmount: null == taxAmount ? _self.taxAmount : taxAmount // ignore: cast_nullable_to_non_nullable
as int,total: null == total ? _self.total : total // ignore: cast_nullable_to_non_nullable
as int,received: null == received ? _self.received : received // ignore: cast_nullable_to_non_nullable
as int,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as TransactionStatus,voidReason: freezed == voidReason ? _self.voidReason : voidReason // ignore: cast_nullable_to_non_nullable
as String?,deliveryFee: freezed == deliveryFee ? _self.deliveryFee : deliveryFee // ignore: cast_nullable_to_non_nullable
as int?,deliveryCourier: freezed == deliveryCourier ? _self.deliveryCourier : deliveryCourier // ignore: cast_nullable_to_non_nullable
as String?,deliveryFeeCharged: null == deliveryFeeCharged ? _self.deliveryFeeCharged : deliveryFeeCharged // ignore: cast_nullable_to_non_nullable
as bool,discount: null == discount ? _self.discount : discount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
mixin _$StockMovementView {

 String get id; String get productId; StockMovementType get type; int get qtyChange; int get stockAfter; DateTime get createdAt; String? get note;
/// Create a copy of StockMovementView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StockMovementViewCopyWith<StockMovementView> get copyWith => _$StockMovementViewCopyWithImpl<StockMovementView>(this as StockMovementView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as StockMovementView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StockMovementView&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.productId, _this.productId) || other.productId == _this.productId)&&(identical(other.type, _this.type) || other.type == _this.type)&&(identical(other.qtyChange, _this.qtyChange) || other.qtyChange == _this.qtyChange)&&(identical(other.stockAfter, _this.stockAfter) || other.stockAfter == _this.stockAfter)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.note, _this.note) || other.note == _this.note));
}


@override
int get hashCode {
  final _this = this as StockMovementView;
  return Object.hash(runtimeType,_this.id,_this.productId,_this.type,_this.qtyChange,_this.stockAfter,_this.createdAt,_this.note);
}

@override
String toString() {
  final _this = this as StockMovementView;
  return 'StockMovementView(id: ${_this.id}, productId: ${_this.productId}, type: ${_this.type}, qtyChange: ${_this.qtyChange}, stockAfter: ${_this.stockAfter}, createdAt: ${_this.createdAt}, note: ${_this.note})';
}


}

/// @nodoc
abstract mixin class $StockMovementViewCopyWith<$Res>  {
  factory $StockMovementViewCopyWith(StockMovementView value, $Res Function(StockMovementView) _then) = _$StockMovementViewCopyWithImpl;
@useResult
$Res call({
 String id, String productId, StockMovementType type, int qtyChange, int stockAfter, DateTime createdAt, String? note
});




}
/// @nodoc
class _$StockMovementViewCopyWithImpl<$Res>
    implements $StockMovementViewCopyWith<$Res> {
  _$StockMovementViewCopyWithImpl(this._self, this._then);

  final StockMovementView _self;
  final $Res Function(StockMovementView) _then;

/// Create a copy of StockMovementView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? productId = null,Object? type = null,Object? qtyChange = null,Object? stockAfter = null,Object? createdAt = null,Object? note = freezed,}) {
  return _then(StockMovementView(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,productId: null == productId ? _self.productId : productId // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as StockMovementType,qtyChange: null == qtyChange ? _self.qtyChange : qtyChange // ignore: cast_nullable_to_non_nullable
as int,stockAfter: null == stockAfter ? _self.stockAfter : stockAfter // ignore: cast_nullable_to_non_nullable
as int,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [StockMovementView].
extension StockMovementViewPatterns on StockMovementView {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _StockMovementView value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _StockMovementView() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _StockMovementView value)  $default,){
final _that = this;
switch (_that) {
case _StockMovementView():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _StockMovementView value)?  $default,){
final _that = this;
switch (_that) {
case _StockMovementView() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String productId,  StockMovementType type,  int qtyChange,  int stockAfter,  DateTime createdAt,  String? note)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _StockMovementView() when $default != null:
return $default(_that.id,_that.productId,_that.type,_that.qtyChange,_that.stockAfter,_that.createdAt,_that.note);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String productId,  StockMovementType type,  int qtyChange,  int stockAfter,  DateTime createdAt,  String? note)  $default,) {final _that = this;
switch (_that) {
case _StockMovementView():
return $default(_that.id,_that.productId,_that.type,_that.qtyChange,_that.stockAfter,_that.createdAt,_that.note);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String productId,  StockMovementType type,  int qtyChange,  int stockAfter,  DateTime createdAt,  String? note)?  $default,) {final _that = this;
switch (_that) {
case _StockMovementView() when $default != null:
return $default(_that.id,_that.productId,_that.type,_that.qtyChange,_that.stockAfter,_that.createdAt,_that.note);case _:
  return null;

}
}

}

/// @nodoc


class _StockMovementView implements StockMovementView {
  const _StockMovementView({required this.id, required this.productId, required this.type, required this.qtyChange, required this.stockAfter, required this.createdAt, this.note});
  

@override final  String id;
@override final  String productId;
@override final  StockMovementType type;
@override final  int qtyChange;
@override final  int stockAfter;
@override final  DateTime createdAt;
@override final  String? note;

/// Create a copy of StockMovementView
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StockMovementViewCopyWith<_StockMovementView> get copyWith => __$StockMovementViewCopyWithImpl<_StockMovementView>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _StockMovementView&&(identical(other.id, id) || other.id == id)&&(identical(other.productId, productId) || other.productId == productId)&&(identical(other.type, type) || other.type == type)&&(identical(other.qtyChange, qtyChange) || other.qtyChange == qtyChange)&&(identical(other.stockAfter, stockAfter) || other.stockAfter == stockAfter)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.note, note) || other.note == note));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,productId,type,qtyChange,stockAfter,createdAt,note);
}

@override
String toString() {
    return 'StockMovementView(id: $id, productId: $productId, type: $type, qtyChange: $qtyChange, stockAfter: $stockAfter, createdAt: $createdAt, note: $note)';
}


}

/// @nodoc
abstract mixin class _$StockMovementViewCopyWith<$Res> implements $StockMovementViewCopyWith<$Res> {
  factory _$StockMovementViewCopyWith(_StockMovementView value, $Res Function(_StockMovementView) _then) = __$StockMovementViewCopyWithImpl;
@override @useResult
$Res call({
 String id, String productId, StockMovementType type, int qtyChange, int stockAfter, DateTime createdAt, String? note
});




}
/// @nodoc
class __$StockMovementViewCopyWithImpl<$Res>
    implements _$StockMovementViewCopyWith<$Res> {
  __$StockMovementViewCopyWithImpl(this._self, this._then);

  final _StockMovementView _self;
  final $Res Function(_StockMovementView) _then;

/// Create a copy of StockMovementView
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? productId = null,Object? type = null,Object? qtyChange = null,Object? stockAfter = null,Object? createdAt = null,Object? note = freezed,}) {
  return _then(_StockMovementView(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,productId: null == productId ? _self.productId : productId // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as StockMovementType,qtyChange: null == qtyChange ? _self.qtyChange : qtyChange // ignore: cast_nullable_to_non_nullable
as int,stockAfter: null == stockAfter ? _self.stockAfter : stockAfter // ignore: cast_nullable_to_non_nullable
as int,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
mixin _$StoreSettings {

 bool get setupDone; String get storeName; String get address; String get phone; String get receiptHeader; String get receiptFooter; String? get logoPath; String get receiptPrefix;/// true: nomor struk mulai dari 1 setiap hari (INV-261121-0001).
 bool get dailyReset; TaxSettings get tax; PaperWidth get paper; String? get printerAddress; String? get printerName; String get userName; String? get userPhotoPath;/// Tarif listrik PLN dalam sen per kWh: Rp1.444,70 = 144470.
 int get plnTariffSen;/// Hari kerja per minggu (5, 6, atau 7) dan tanggal libur tambahan; dasar hitung hari buka BEP.
 int get workDaysPerWeek; List<DateTime> get closedDates;/// Warna merek ARGB untuk aksen app dan Excel, diambil dari logo atau dipilih. Null = hitam.
 int? get brandColor;/// Tema warna: 'warm', 'light', atau 'dark' (PosScheme di pos_ui).
 String get colorScheme;/// Gambar QRIS toko: ditampilkan saat bayar QRIS dan bisa dikirim ke pelanggan.
 String? get qrisImagePath;/// Kurir/provider delivery buatan toko, di luar [deliveryCouriers].
 List<String> get customCouriers;/// Cetak baris "Potongan harga" di struk.
 bool get showSavings;
/// Create a copy of StoreSettings
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StoreSettingsCopyWith<StoreSettings> get copyWith => _$StoreSettingsCopyWithImpl<StoreSettings>(this as StoreSettings, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as StoreSettings;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StoreSettings&&(identical(other.setupDone, _this.setupDone) || other.setupDone == _this.setupDone)&&(identical(other.storeName, _this.storeName) || other.storeName == _this.storeName)&&(identical(other.address, _this.address) || other.address == _this.address)&&(identical(other.phone, _this.phone) || other.phone == _this.phone)&&(identical(other.receiptHeader, _this.receiptHeader) || other.receiptHeader == _this.receiptHeader)&&(identical(other.receiptFooter, _this.receiptFooter) || other.receiptFooter == _this.receiptFooter)&&(identical(other.logoPath, _this.logoPath) || other.logoPath == _this.logoPath)&&(identical(other.receiptPrefix, _this.receiptPrefix) || other.receiptPrefix == _this.receiptPrefix)&&(identical(other.dailyReset, _this.dailyReset) || other.dailyReset == _this.dailyReset)&&(identical(other.tax, _this.tax) || other.tax == _this.tax)&&(identical(other.paper, _this.paper) || other.paper == _this.paper)&&(identical(other.printerAddress, _this.printerAddress) || other.printerAddress == _this.printerAddress)&&(identical(other.printerName, _this.printerName) || other.printerName == _this.printerName)&&(identical(other.userName, _this.userName) || other.userName == _this.userName)&&(identical(other.userPhotoPath, _this.userPhotoPath) || other.userPhotoPath == _this.userPhotoPath)&&(identical(other.plnTariffSen, _this.plnTariffSen) || other.plnTariffSen == _this.plnTariffSen)&&(identical(other.workDaysPerWeek, _this.workDaysPerWeek) || other.workDaysPerWeek == _this.workDaysPerWeek)&&const DeepCollectionEquality().equals(other.closedDates, _this.closedDates)&&(identical(other.brandColor, _this.brandColor) || other.brandColor == _this.brandColor)&&(identical(other.colorScheme, _this.colorScheme) || other.colorScheme == _this.colorScheme)&&(identical(other.qrisImagePath, _this.qrisImagePath) || other.qrisImagePath == _this.qrisImagePath)&&const DeepCollectionEquality().equals(other.customCouriers, _this.customCouriers)&&(identical(other.showSavings, _this.showSavings) || other.showSavings == _this.showSavings));
}


@override
int get hashCode {
  final _this = this as StoreSettings;
  return Object.hashAll([runtimeType,_this.setupDone,_this.storeName,_this.address,_this.phone,_this.receiptHeader,_this.receiptFooter,_this.logoPath,_this.receiptPrefix,_this.dailyReset,_this.tax,_this.paper,_this.printerAddress,_this.printerName,_this.userName,_this.userPhotoPath,_this.plnTariffSen,_this.workDaysPerWeek,const DeepCollectionEquality().hash(_this.closedDates),_this.brandColor,_this.colorScheme,_this.qrisImagePath,const DeepCollectionEquality().hash(_this.customCouriers),_this.showSavings]);
}

@override
String toString() {
  final _this = this as StoreSettings;
  return 'StoreSettings(setupDone: ${_this.setupDone}, storeName: ${_this.storeName}, address: ${_this.address}, phone: ${_this.phone}, receiptHeader: ${_this.receiptHeader}, receiptFooter: ${_this.receiptFooter}, logoPath: ${_this.logoPath}, receiptPrefix: ${_this.receiptPrefix}, dailyReset: ${_this.dailyReset}, tax: ${_this.tax}, paper: ${_this.paper}, printerAddress: ${_this.printerAddress}, printerName: ${_this.printerName}, userName: ${_this.userName}, userPhotoPath: ${_this.userPhotoPath}, plnTariffSen: ${_this.plnTariffSen}, workDaysPerWeek: ${_this.workDaysPerWeek}, closedDates: ${_this.closedDates}, brandColor: ${_this.brandColor}, colorScheme: ${_this.colorScheme}, qrisImagePath: ${_this.qrisImagePath}, customCouriers: ${_this.customCouriers}, showSavings: ${_this.showSavings})';
}


}

/// @nodoc
abstract mixin class $StoreSettingsCopyWith<$Res>  {
  factory $StoreSettingsCopyWith(StoreSettings value, $Res Function(StoreSettings) _then) = _$StoreSettingsCopyWithImpl;
@useResult
$Res call({
 bool setupDone, String storeName, String address, String phone, String receiptHeader, String receiptFooter, String? logoPath, String receiptPrefix, bool dailyReset, TaxSettings tax, PaperWidth paper, String? printerAddress, String? printerName, String userName, String? userPhotoPath, int plnTariffSen, int workDaysPerWeek, List<DateTime> closedDates, int? brandColor, String colorScheme, String? qrisImagePath, List<String> customCouriers, bool showSavings
});


$TaxSettingsCopyWith<$Res> get tax;

}
/// @nodoc
class _$StoreSettingsCopyWithImpl<$Res>
    implements $StoreSettingsCopyWith<$Res> {
  _$StoreSettingsCopyWithImpl(this._self, this._then);

  final StoreSettings _self;
  final $Res Function(StoreSettings) _then;

/// Create a copy of StoreSettings
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? setupDone = null,Object? storeName = null,Object? address = null,Object? phone = null,Object? receiptHeader = null,Object? receiptFooter = null,Object? logoPath = freezed,Object? receiptPrefix = null,Object? dailyReset = null,Object? tax = null,Object? paper = null,Object? printerAddress = freezed,Object? printerName = freezed,Object? userName = null,Object? userPhotoPath = freezed,Object? plnTariffSen = null,Object? workDaysPerWeek = null,Object? closedDates = null,Object? brandColor = freezed,Object? colorScheme = null,Object? qrisImagePath = freezed,Object? customCouriers = null,Object? showSavings = null,}) {
  return _then(StoreSettings(
setupDone: null == setupDone ? _self.setupDone : setupDone // ignore: cast_nullable_to_non_nullable
as bool,storeName: null == storeName ? _self.storeName : storeName // ignore: cast_nullable_to_non_nullable
as String,address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String,phone: null == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String,receiptHeader: null == receiptHeader ? _self.receiptHeader : receiptHeader // ignore: cast_nullable_to_non_nullable
as String,receiptFooter: null == receiptFooter ? _self.receiptFooter : receiptFooter // ignore: cast_nullable_to_non_nullable
as String,logoPath: freezed == logoPath ? _self.logoPath : logoPath // ignore: cast_nullable_to_non_nullable
as String?,receiptPrefix: null == receiptPrefix ? _self.receiptPrefix : receiptPrefix // ignore: cast_nullable_to_non_nullable
as String,dailyReset: null == dailyReset ? _self.dailyReset : dailyReset // ignore: cast_nullable_to_non_nullable
as bool,tax: null == tax ? _self.tax : tax // ignore: cast_nullable_to_non_nullable
as TaxSettings,paper: null == paper ? _self.paper : paper // ignore: cast_nullable_to_non_nullable
as PaperWidth,printerAddress: freezed == printerAddress ? _self.printerAddress : printerAddress // ignore: cast_nullable_to_non_nullable
as String?,printerName: freezed == printerName ? _self.printerName : printerName // ignore: cast_nullable_to_non_nullable
as String?,userName: null == userName ? _self.userName : userName // ignore: cast_nullable_to_non_nullable
as String,userPhotoPath: freezed == userPhotoPath ? _self.userPhotoPath : userPhotoPath // ignore: cast_nullable_to_non_nullable
as String?,plnTariffSen: null == plnTariffSen ? _self.plnTariffSen : plnTariffSen // ignore: cast_nullable_to_non_nullable
as int,workDaysPerWeek: null == workDaysPerWeek ? _self.workDaysPerWeek : workDaysPerWeek // ignore: cast_nullable_to_non_nullable
as int,closedDates: null == closedDates ? _self.closedDates : closedDates // ignore: cast_nullable_to_non_nullable
as List<DateTime>,brandColor: freezed == brandColor ? _self.brandColor : brandColor // ignore: cast_nullable_to_non_nullable
as int?,colorScheme: null == colorScheme ? _self.colorScheme : colorScheme // ignore: cast_nullable_to_non_nullable
as String,qrisImagePath: freezed == qrisImagePath ? _self.qrisImagePath : qrisImagePath // ignore: cast_nullable_to_non_nullable
as String?,customCouriers: null == customCouriers ? _self.customCouriers : customCouriers // ignore: cast_nullable_to_non_nullable
as List<String>,showSavings: null == showSavings ? _self.showSavings : showSavings // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}
/// Create a copy of StoreSettings
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TaxSettingsCopyWith<$Res> get tax {
  
  return $TaxSettingsCopyWith<$Res>(_self.tax, (value) {
    return _then(_self.copyWith(tax: value));
  });
}
}


/// Adds pattern-matching-related methods to [StoreSettings].
extension StoreSettingsPatterns on StoreSettings {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _StoreSettings value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _StoreSettings() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _StoreSettings value)  $default,){
final _that = this;
switch (_that) {
case _StoreSettings():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _StoreSettings value)?  $default,){
final _that = this;
switch (_that) {
case _StoreSettings() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool setupDone,  String storeName,  String address,  String phone,  String receiptHeader,  String receiptFooter,  String? logoPath,  String receiptPrefix,  bool dailyReset,  TaxSettings tax,  PaperWidth paper,  String? printerAddress,  String? printerName,  String userName,  String? userPhotoPath,  int plnTariffSen,  int workDaysPerWeek,  List<DateTime> closedDates,  int? brandColor,  String colorScheme,  String? qrisImagePath,  List<String> customCouriers,  bool showSavings)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _StoreSettings() when $default != null:
return $default(_that.setupDone,_that.storeName,_that.address,_that.phone,_that.receiptHeader,_that.receiptFooter,_that.logoPath,_that.receiptPrefix,_that.dailyReset,_that.tax,_that.paper,_that.printerAddress,_that.printerName,_that.userName,_that.userPhotoPath,_that.plnTariffSen,_that.workDaysPerWeek,_that.closedDates,_that.brandColor,_that.colorScheme,_that.qrisImagePath,_that.customCouriers,_that.showSavings);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool setupDone,  String storeName,  String address,  String phone,  String receiptHeader,  String receiptFooter,  String? logoPath,  String receiptPrefix,  bool dailyReset,  TaxSettings tax,  PaperWidth paper,  String? printerAddress,  String? printerName,  String userName,  String? userPhotoPath,  int plnTariffSen,  int workDaysPerWeek,  List<DateTime> closedDates,  int? brandColor,  String colorScheme,  String? qrisImagePath,  List<String> customCouriers,  bool showSavings)  $default,) {final _that = this;
switch (_that) {
case _StoreSettings():
return $default(_that.setupDone,_that.storeName,_that.address,_that.phone,_that.receiptHeader,_that.receiptFooter,_that.logoPath,_that.receiptPrefix,_that.dailyReset,_that.tax,_that.paper,_that.printerAddress,_that.printerName,_that.userName,_that.userPhotoPath,_that.plnTariffSen,_that.workDaysPerWeek,_that.closedDates,_that.brandColor,_that.colorScheme,_that.qrisImagePath,_that.customCouriers,_that.showSavings);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool setupDone,  String storeName,  String address,  String phone,  String receiptHeader,  String receiptFooter,  String? logoPath,  String receiptPrefix,  bool dailyReset,  TaxSettings tax,  PaperWidth paper,  String? printerAddress,  String? printerName,  String userName,  String? userPhotoPath,  int plnTariffSen,  int workDaysPerWeek,  List<DateTime> closedDates,  int? brandColor,  String colorScheme,  String? qrisImagePath,  List<String> customCouriers,  bool showSavings)?  $default,) {final _that = this;
switch (_that) {
case _StoreSettings() when $default != null:
return $default(_that.setupDone,_that.storeName,_that.address,_that.phone,_that.receiptHeader,_that.receiptFooter,_that.logoPath,_that.receiptPrefix,_that.dailyReset,_that.tax,_that.paper,_that.printerAddress,_that.printerName,_that.userName,_that.userPhotoPath,_that.plnTariffSen,_that.workDaysPerWeek,_that.closedDates,_that.brandColor,_that.colorScheme,_that.qrisImagePath,_that.customCouriers,_that.showSavings);case _:
  return null;

}
}

}

/// @nodoc


class _StoreSettings implements StoreSettings {
  const _StoreSettings({this.setupDone = false, this.storeName = '', this.address = '', this.phone = '', this.receiptHeader = '', this.receiptFooter = 'Terima kasih atas kunjungan Anda', this.logoPath, this.receiptPrefix = 'INV', this.dailyReset = true, this.tax = const TaxSettings(), this.paper = PaperWidth.mm58, this.printerAddress, this.printerName, this.userName = 'Pengguna', this.userPhotoPath, this.plnTariffSen = defaultPlnTariffSen, this.workDaysPerWeek = defaultWorkDaysPerWeek,  List<DateTime> closedDates = const <DateTime>[], this.brandColor, this.colorScheme = 'warm', this.qrisImagePath,  List<String> customCouriers = const <String>[], this.showSavings = false}): _closedDates = closedDates,_customCouriers = customCouriers;
  

@override@JsonKey() final  bool setupDone;
@override@JsonKey() final  String storeName;
@override@JsonKey() final  String address;
@override@JsonKey() final  String phone;
@override@JsonKey() final  String receiptHeader;
@override@JsonKey() final  String receiptFooter;
@override final  String? logoPath;
@override@JsonKey() final  String receiptPrefix;
/// true: nomor struk mulai dari 1 setiap hari (INV-261121-0001).
@override@JsonKey() final  bool dailyReset;
@override@JsonKey() final  TaxSettings tax;
@override@JsonKey() final  PaperWidth paper;
@override final  String? printerAddress;
@override final  String? printerName;
@override@JsonKey() final  String userName;
@override final  String? userPhotoPath;
/// Tarif listrik PLN dalam sen per kWh: Rp1.444,70 = 144470.
@override@JsonKey() final  int plnTariffSen;
/// Hari kerja per minggu (5, 6, atau 7) dan tanggal libur tambahan; dasar hitung hari buka BEP.
@override@JsonKey() final  int workDaysPerWeek;
 final  List<DateTime> _closedDates;
@override@JsonKey() List<DateTime> get closedDates {
  if (_closedDates is EqualUnmodifiableListView) return _closedDates;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_closedDates);
}

/// Warna merek ARGB untuk aksen app dan Excel, diambil dari logo atau dipilih. Null = hitam.
@override final  int? brandColor;
/// Tema warna: 'warm', 'light', atau 'dark' (PosScheme di pos_ui).
@override@JsonKey() final  String colorScheme;
/// Gambar QRIS toko: ditampilkan saat bayar QRIS dan bisa dikirim ke pelanggan.
@override final  String? qrisImagePath;
/// Kurir/provider delivery buatan toko, di luar [deliveryCouriers].
 final  List<String> _customCouriers;
/// Kurir/provider delivery buatan toko, di luar [deliveryCouriers].
@override@JsonKey() List<String> get customCouriers {
  if (_customCouriers is EqualUnmodifiableListView) return _customCouriers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_customCouriers);
}

/// Cetak baris "Potongan harga" di struk.
@override@JsonKey() final  bool showSavings;

/// Create a copy of StoreSettings
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StoreSettingsCopyWith<_StoreSettings> get copyWith => __$StoreSettingsCopyWithImpl<_StoreSettings>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _StoreSettings&&(identical(other.setupDone, setupDone) || other.setupDone == setupDone)&&(identical(other.storeName, storeName) || other.storeName == storeName)&&(identical(other.address, address) || other.address == address)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.receiptHeader, receiptHeader) || other.receiptHeader == receiptHeader)&&(identical(other.receiptFooter, receiptFooter) || other.receiptFooter == receiptFooter)&&(identical(other.logoPath, logoPath) || other.logoPath == logoPath)&&(identical(other.receiptPrefix, receiptPrefix) || other.receiptPrefix == receiptPrefix)&&(identical(other.dailyReset, dailyReset) || other.dailyReset == dailyReset)&&(identical(other.tax, tax) || other.tax == tax)&&(identical(other.paper, paper) || other.paper == paper)&&(identical(other.printerAddress, printerAddress) || other.printerAddress == printerAddress)&&(identical(other.printerName, printerName) || other.printerName == printerName)&&(identical(other.userName, userName) || other.userName == userName)&&(identical(other.userPhotoPath, userPhotoPath) || other.userPhotoPath == userPhotoPath)&&(identical(other.plnTariffSen, plnTariffSen) || other.plnTariffSen == plnTariffSen)&&(identical(other.workDaysPerWeek, workDaysPerWeek) || other.workDaysPerWeek == workDaysPerWeek)&&const DeepCollectionEquality().equals(other.closedDates, _closedDates)&&(identical(other.brandColor, brandColor) || other.brandColor == brandColor)&&(identical(other.colorScheme, colorScheme) || other.colorScheme == colorScheme)&&(identical(other.qrisImagePath, qrisImagePath) || other.qrisImagePath == qrisImagePath)&&const DeepCollectionEquality().equals(other.customCouriers, _customCouriers)&&(identical(other.showSavings, showSavings) || other.showSavings == showSavings));
}


@override
int get hashCode {
    return Object.hashAll([runtimeType,setupDone,storeName,address,phone,receiptHeader,receiptFooter,logoPath,receiptPrefix,dailyReset,tax,paper,printerAddress,printerName,userName,userPhotoPath,plnTariffSen,workDaysPerWeek,const DeepCollectionEquality().hash(_closedDates),brandColor,colorScheme,qrisImagePath,const DeepCollectionEquality().hash(_customCouriers),showSavings]);
}

@override
String toString() {
    return 'StoreSettings(setupDone: $setupDone, storeName: $storeName, address: $address, phone: $phone, receiptHeader: $receiptHeader, receiptFooter: $receiptFooter, logoPath: $logoPath, receiptPrefix: $receiptPrefix, dailyReset: $dailyReset, tax: $tax, paper: $paper, printerAddress: $printerAddress, printerName: $printerName, userName: $userName, userPhotoPath: $userPhotoPath, plnTariffSen: $plnTariffSen, workDaysPerWeek: $workDaysPerWeek, closedDates: $closedDates, brandColor: $brandColor, colorScheme: $colorScheme, qrisImagePath: $qrisImagePath, customCouriers: $customCouriers, showSavings: $showSavings)';
}


}

/// @nodoc
abstract mixin class _$StoreSettingsCopyWith<$Res> implements $StoreSettingsCopyWith<$Res> {
  factory _$StoreSettingsCopyWith(_StoreSettings value, $Res Function(_StoreSettings) _then) = __$StoreSettingsCopyWithImpl;
@override @useResult
$Res call({
 bool setupDone, String storeName, String address, String phone, String receiptHeader, String receiptFooter, String? logoPath, String receiptPrefix, bool dailyReset, TaxSettings tax, PaperWidth paper, String? printerAddress, String? printerName, String userName, String? userPhotoPath, int plnTariffSen, int workDaysPerWeek, List<DateTime> closedDates, int? brandColor, String colorScheme, String? qrisImagePath, List<String> customCouriers, bool showSavings
});


@override $TaxSettingsCopyWith<$Res> get tax;

}
/// @nodoc
class __$StoreSettingsCopyWithImpl<$Res>
    implements _$StoreSettingsCopyWith<$Res> {
  __$StoreSettingsCopyWithImpl(this._self, this._then);

  final _StoreSettings _self;
  final $Res Function(_StoreSettings) _then;

/// Create a copy of StoreSettings
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? setupDone = null,Object? storeName = null,Object? address = null,Object? phone = null,Object? receiptHeader = null,Object? receiptFooter = null,Object? logoPath = freezed,Object? receiptPrefix = null,Object? dailyReset = null,Object? tax = null,Object? paper = null,Object? printerAddress = freezed,Object? printerName = freezed,Object? userName = null,Object? userPhotoPath = freezed,Object? plnTariffSen = null,Object? workDaysPerWeek = null,Object? closedDates = null,Object? brandColor = freezed,Object? colorScheme = null,Object? qrisImagePath = freezed,Object? customCouriers = null,Object? showSavings = null,}) {
  return _then(_StoreSettings(
setupDone: null == setupDone ? _self.setupDone : setupDone // ignore: cast_nullable_to_non_nullable
as bool,storeName: null == storeName ? _self.storeName : storeName // ignore: cast_nullable_to_non_nullable
as String,address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String,phone: null == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String,receiptHeader: null == receiptHeader ? _self.receiptHeader : receiptHeader // ignore: cast_nullable_to_non_nullable
as String,receiptFooter: null == receiptFooter ? _self.receiptFooter : receiptFooter // ignore: cast_nullable_to_non_nullable
as String,logoPath: freezed == logoPath ? _self.logoPath : logoPath // ignore: cast_nullable_to_non_nullable
as String?,receiptPrefix: null == receiptPrefix ? _self.receiptPrefix : receiptPrefix // ignore: cast_nullable_to_non_nullable
as String,dailyReset: null == dailyReset ? _self.dailyReset : dailyReset // ignore: cast_nullable_to_non_nullable
as bool,tax: null == tax ? _self.tax : tax // ignore: cast_nullable_to_non_nullable
as TaxSettings,paper: null == paper ? _self.paper : paper // ignore: cast_nullable_to_non_nullable
as PaperWidth,printerAddress: freezed == printerAddress ? _self.printerAddress : printerAddress // ignore: cast_nullable_to_non_nullable
as String?,printerName: freezed == printerName ? _self.printerName : printerName // ignore: cast_nullable_to_non_nullable
as String?,userName: null == userName ? _self.userName : userName // ignore: cast_nullable_to_non_nullable
as String,userPhotoPath: freezed == userPhotoPath ? _self.userPhotoPath : userPhotoPath // ignore: cast_nullable_to_non_nullable
as String?,plnTariffSen: null == plnTariffSen ? _self.plnTariffSen : plnTariffSen // ignore: cast_nullable_to_non_nullable
as int,workDaysPerWeek: null == workDaysPerWeek ? _self.workDaysPerWeek : workDaysPerWeek // ignore: cast_nullable_to_non_nullable
as int,closedDates: null == closedDates ? _self._closedDates : closedDates // ignore: cast_nullable_to_non_nullable
as List<DateTime>,brandColor: freezed == brandColor ? _self.brandColor : brandColor // ignore: cast_nullable_to_non_nullable
as int?,colorScheme: null == colorScheme ? _self.colorScheme : colorScheme // ignore: cast_nullable_to_non_nullable
as String,qrisImagePath: freezed == qrisImagePath ? _self.qrisImagePath : qrisImagePath // ignore: cast_nullable_to_non_nullable
as String?,customCouriers: null == customCouriers ? _self._customCouriers : customCouriers // ignore: cast_nullable_to_non_nullable
as List<String>,showSavings: null == showSavings ? _self.showSavings : showSavings // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

/// Create a copy of StoreSettings
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TaxSettingsCopyWith<$Res> get tax {
  
  return $TaxSettingsCopyWith<$Res>(_self.tax, (value) {
    return _then(_self.copyWith(tax: value));
  });
}
}

/// @nodoc
mixin _$ReceiptLine {

 String get text; bool get bold;
/// Create a copy of ReceiptLine
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ReceiptLineCopyWith<ReceiptLine> get copyWith => _$ReceiptLineCopyWithImpl<ReceiptLine>(this as ReceiptLine, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ReceiptLine;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ReceiptLine&&(identical(other.text, _this.text) || other.text == _this.text)&&(identical(other.bold, _this.bold) || other.bold == _this.bold));
}


@override
int get hashCode {
  final _this = this as ReceiptLine;
  return Object.hash(runtimeType,_this.text,_this.bold);
}

@override
String toString() {
  final _this = this as ReceiptLine;
  return 'ReceiptLine(text: ${_this.text}, bold: ${_this.bold})';
}


}

/// @nodoc
abstract mixin class $ReceiptLineCopyWith<$Res>  {
  factory $ReceiptLineCopyWith(ReceiptLine value, $Res Function(ReceiptLine) _then) = _$ReceiptLineCopyWithImpl;
@useResult
$Res call({
 String text, bool bold
});




}
/// @nodoc
class _$ReceiptLineCopyWithImpl<$Res>
    implements $ReceiptLineCopyWith<$Res> {
  _$ReceiptLineCopyWithImpl(this._self, this._then);

  final ReceiptLine _self;
  final $Res Function(ReceiptLine) _then;

/// Create a copy of ReceiptLine
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? text = null,Object? bold = null,}) {
  return _then(ReceiptLine(
null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,bold: null == bold ? _self.bold : bold // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [ReceiptLine].
extension ReceiptLinePatterns on ReceiptLine {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ReceiptLine value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ReceiptLine() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ReceiptLine value)  $default,){
final _that = this;
switch (_that) {
case _ReceiptLine():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ReceiptLine value)?  $default,){
final _that = this;
switch (_that) {
case _ReceiptLine() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String text,  bool bold)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ReceiptLine() when $default != null:
return $default(_that.text,_that.bold);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String text,  bool bold)  $default,) {final _that = this;
switch (_that) {
case _ReceiptLine():
return $default(_that.text,_that.bold);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String text,  bool bold)?  $default,) {final _that = this;
switch (_that) {
case _ReceiptLine() when $default != null:
return $default(_that.text,_that.bold);case _:
  return null;

}
}

}

/// @nodoc


class _ReceiptLine implements ReceiptLine {
  const _ReceiptLine(this.text, {this.bold = false});
  

@override final  String text;
@override@JsonKey() final  bool bold;

/// Create a copy of ReceiptLine
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ReceiptLineCopyWith<_ReceiptLine> get copyWith => __$ReceiptLineCopyWithImpl<_ReceiptLine>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ReceiptLine&&(identical(other.text, text) || other.text == text)&&(identical(other.bold, bold) || other.bold == bold));
}


@override
int get hashCode {
    return Object.hash(runtimeType,text,bold);
}

@override
String toString() {
    return 'ReceiptLine(text: $text, bold: $bold)';
}


}

/// @nodoc
abstract mixin class _$ReceiptLineCopyWith<$Res> implements $ReceiptLineCopyWith<$Res> {
  factory _$ReceiptLineCopyWith(_ReceiptLine value, $Res Function(_ReceiptLine) _then) = __$ReceiptLineCopyWithImpl;
@override @useResult
$Res call({
 String text, bool bold
});




}
/// @nodoc
class __$ReceiptLineCopyWithImpl<$Res>
    implements _$ReceiptLineCopyWith<$Res> {
  __$ReceiptLineCopyWithImpl(this._self, this._then);

  final _ReceiptLine _self;
  final $Res Function(_ReceiptLine) _then;

/// Create a copy of ReceiptLine
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? text = null,Object? bold = null,}) {
  return _then(_ReceiptLine(
null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,bold: null == bold ? _self.bold : bold // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc
mixin _$ExpenseView {

 String get id; String get category; int get amount; ExpensePaymentSource get source; DateTime get createdAt;/// Tanggal laporan (bisa berbeda dari [createdAt] bila dicatat untuk hari lain).
 DateTime? get businessDate; String? get item; String? get note; CostType get costType;/// Pembelian bahan habis pakai (gas, minyak); mengubah harga terakhirnya.
 String? get consumableId;/// Jumlah unit yang dibeli (tabung, jerigen). Hanya dipakai bila [consumableId] terisi.
 int get qty;/// Tagihan listrik PLN bulanan; bagian alat yang sudah di HPP dikurangkan dari biaya tetap.
 bool get isPlnBill;
/// Create a copy of ExpenseView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ExpenseViewCopyWith<ExpenseView> get copyWith => _$ExpenseViewCopyWithImpl<ExpenseView>(this as ExpenseView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ExpenseView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ExpenseView&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.category, _this.category) || other.category == _this.category)&&(identical(other.amount, _this.amount) || other.amount == _this.amount)&&(identical(other.source, _this.source) || other.source == _this.source)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.businessDate, _this.businessDate) || other.businessDate == _this.businessDate)&&(identical(other.item, _this.item) || other.item == _this.item)&&(identical(other.note, _this.note) || other.note == _this.note)&&(identical(other.costType, _this.costType) || other.costType == _this.costType)&&(identical(other.consumableId, _this.consumableId) || other.consumableId == _this.consumableId)&&(identical(other.qty, _this.qty) || other.qty == _this.qty)&&(identical(other.isPlnBill, _this.isPlnBill) || other.isPlnBill == _this.isPlnBill));
}


@override
int get hashCode {
  final _this = this as ExpenseView;
  return Object.hash(runtimeType,_this.id,_this.category,_this.amount,_this.source,_this.createdAt,_this.businessDate,_this.item,_this.note,_this.costType,_this.consumableId,_this.qty,_this.isPlnBill);
}

@override
String toString() {
  final _this = this as ExpenseView;
  return 'ExpenseView(id: ${_this.id}, category: ${_this.category}, amount: ${_this.amount}, source: ${_this.source}, createdAt: ${_this.createdAt}, businessDate: ${_this.businessDate}, item: ${_this.item}, note: ${_this.note}, costType: ${_this.costType}, consumableId: ${_this.consumableId}, qty: ${_this.qty}, isPlnBill: ${_this.isPlnBill})';
}


}

/// @nodoc
abstract mixin class $ExpenseViewCopyWith<$Res>  {
  factory $ExpenseViewCopyWith(ExpenseView value, $Res Function(ExpenseView) _then) = _$ExpenseViewCopyWithImpl;
@useResult
$Res call({
 String id, String category, int amount, ExpensePaymentSource source, DateTime createdAt, DateTime? businessDate, String? item, String? note, CostType costType, String? consumableId, int qty, bool isPlnBill
});




}
/// @nodoc
class _$ExpenseViewCopyWithImpl<$Res>
    implements $ExpenseViewCopyWith<$Res> {
  _$ExpenseViewCopyWithImpl(this._self, this._then);

  final ExpenseView _self;
  final $Res Function(ExpenseView) _then;

/// Create a copy of ExpenseView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? category = null,Object? amount = null,Object? source = null,Object? createdAt = null,Object? businessDate = freezed,Object? item = freezed,Object? note = freezed,Object? costType = null,Object? consumableId = freezed,Object? qty = null,Object? isPlnBill = null,}) {
  return _then(ExpenseView(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as String,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as int,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as ExpensePaymentSource,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,businessDate: freezed == businessDate ? _self.businessDate : businessDate // ignore: cast_nullable_to_non_nullable
as DateTime?,item: freezed == item ? _self.item : item // ignore: cast_nullable_to_non_nullable
as String?,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,costType: null == costType ? _self.costType : costType // ignore: cast_nullable_to_non_nullable
as CostType,consumableId: freezed == consumableId ? _self.consumableId : consumableId // ignore: cast_nullable_to_non_nullable
as String?,qty: null == qty ? _self.qty : qty // ignore: cast_nullable_to_non_nullable
as int,isPlnBill: null == isPlnBill ? _self.isPlnBill : isPlnBill // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [ExpenseView].
extension ExpenseViewPatterns on ExpenseView {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ExpenseView value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ExpenseView() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ExpenseView value)  $default,){
final _that = this;
switch (_that) {
case _ExpenseView():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ExpenseView value)?  $default,){
final _that = this;
switch (_that) {
case _ExpenseView() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String category,  int amount,  ExpensePaymentSource source,  DateTime createdAt,  DateTime? businessDate,  String? item,  String? note,  CostType costType,  String? consumableId,  int qty,  bool isPlnBill)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ExpenseView() when $default != null:
return $default(_that.id,_that.category,_that.amount,_that.source,_that.createdAt,_that.businessDate,_that.item,_that.note,_that.costType,_that.consumableId,_that.qty,_that.isPlnBill);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String category,  int amount,  ExpensePaymentSource source,  DateTime createdAt,  DateTime? businessDate,  String? item,  String? note,  CostType costType,  String? consumableId,  int qty,  bool isPlnBill)  $default,) {final _that = this;
switch (_that) {
case _ExpenseView():
return $default(_that.id,_that.category,_that.amount,_that.source,_that.createdAt,_that.businessDate,_that.item,_that.note,_that.costType,_that.consumableId,_that.qty,_that.isPlnBill);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String category,  int amount,  ExpensePaymentSource source,  DateTime createdAt,  DateTime? businessDate,  String? item,  String? note,  CostType costType,  String? consumableId,  int qty,  bool isPlnBill)?  $default,) {final _that = this;
switch (_that) {
case _ExpenseView() when $default != null:
return $default(_that.id,_that.category,_that.amount,_that.source,_that.createdAt,_that.businessDate,_that.item,_that.note,_that.costType,_that.consumableId,_that.qty,_that.isPlnBill);case _:
  return null;

}
}

}

/// @nodoc


class _ExpenseView implements ExpenseView {
  const _ExpenseView({required this.id, required this.category, required this.amount, required this.source, required this.createdAt, this.businessDate, this.item, this.note, this.costType = CostType.fixed, this.consumableId, this.qty = 1, this.isPlnBill = false});
  

@override final  String id;
@override final  String category;
@override final  int amount;
@override final  ExpensePaymentSource source;
@override final  DateTime createdAt;
/// Tanggal laporan (bisa berbeda dari [createdAt] bila dicatat untuk hari lain).
@override final  DateTime? businessDate;
@override final  String? item;
@override final  String? note;
@override@JsonKey() final  CostType costType;
/// Pembelian bahan habis pakai (gas, minyak); mengubah harga terakhirnya.
@override final  String? consumableId;
/// Jumlah unit yang dibeli (tabung, jerigen). Hanya dipakai bila [consumableId] terisi.
@override@JsonKey() final  int qty;
/// Tagihan listrik PLN bulanan; bagian alat yang sudah di HPP dikurangkan dari biaya tetap.
@override@JsonKey() final  bool isPlnBill;

/// Create a copy of ExpenseView
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ExpenseViewCopyWith<_ExpenseView> get copyWith => __$ExpenseViewCopyWithImpl<_ExpenseView>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ExpenseView&&(identical(other.id, id) || other.id == id)&&(identical(other.category, category) || other.category == category)&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.source, source) || other.source == source)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.businessDate, businessDate) || other.businessDate == businessDate)&&(identical(other.item, item) || other.item == item)&&(identical(other.note, note) || other.note == note)&&(identical(other.costType, costType) || other.costType == costType)&&(identical(other.consumableId, consumableId) || other.consumableId == consumableId)&&(identical(other.qty, qty) || other.qty == qty)&&(identical(other.isPlnBill, isPlnBill) || other.isPlnBill == isPlnBill));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,category,amount,source,createdAt,businessDate,item,note,costType,consumableId,qty,isPlnBill);
}

@override
String toString() {
    return 'ExpenseView(id: $id, category: $category, amount: $amount, source: $source, createdAt: $createdAt, businessDate: $businessDate, item: $item, note: $note, costType: $costType, consumableId: $consumableId, qty: $qty, isPlnBill: $isPlnBill)';
}


}

/// @nodoc
abstract mixin class _$ExpenseViewCopyWith<$Res> implements $ExpenseViewCopyWith<$Res> {
  factory _$ExpenseViewCopyWith(_ExpenseView value, $Res Function(_ExpenseView) _then) = __$ExpenseViewCopyWithImpl;
@override @useResult
$Res call({
 String id, String category, int amount, ExpensePaymentSource source, DateTime createdAt, DateTime? businessDate, String? item, String? note, CostType costType, String? consumableId, int qty, bool isPlnBill
});




}
/// @nodoc
class __$ExpenseViewCopyWithImpl<$Res>
    implements _$ExpenseViewCopyWith<$Res> {
  __$ExpenseViewCopyWithImpl(this._self, this._then);

  final _ExpenseView _self;
  final $Res Function(_ExpenseView) _then;

/// Create a copy of ExpenseView
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? category = null,Object? amount = null,Object? source = null,Object? createdAt = null,Object? businessDate = freezed,Object? item = freezed,Object? note = freezed,Object? costType = null,Object? consumableId = freezed,Object? qty = null,Object? isPlnBill = null,}) {
  return _then(_ExpenseView(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as String,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as int,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as ExpensePaymentSource,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,businessDate: freezed == businessDate ? _self.businessDate : businessDate // ignore: cast_nullable_to_non_nullable
as DateTime?,item: freezed == item ? _self.item : item // ignore: cast_nullable_to_non_nullable
as String?,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,costType: null == costType ? _self.costType : costType // ignore: cast_nullable_to_non_nullable
as CostType,consumableId: freezed == consumableId ? _self.consumableId : consumableId // ignore: cast_nullable_to_non_nullable
as String?,qty: null == qty ? _self.qty : qty // ignore: cast_nullable_to_non_nullable
as int,isPlnBill: null == isPlnBill ? _self.isPlnBill : isPlnBill // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc
mixin _$ConsumableView {

 String get id; String get name; ConsumableKind get kind;/// "tabung", "jerigen"; kosong untuk alat.
 String get unitLabel; int get lastPrice; int? get portionsPerUnit; int? get watt; int? get cookMinutes; int get warmWatt; int get warmMinutes; int? get portionsPerCook;/// Sudah dibayar lewat sewa: biaya per porsinya 0.
 bool get includedInRent;/// Jatah per bulan dalam sewa (unit beli untuk gas/minyak, kWh untuk alat). Null = tanpa batas.
 int? get monthlyQuota;
/// Create a copy of ConsumableView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ConsumableViewCopyWith<ConsumableView> get copyWith => _$ConsumableViewCopyWithImpl<ConsumableView>(this as ConsumableView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ConsumableView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ConsumableView&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.unitLabel, _this.unitLabel) || other.unitLabel == _this.unitLabel)&&(identical(other.lastPrice, _this.lastPrice) || other.lastPrice == _this.lastPrice)&&(identical(other.portionsPerUnit, _this.portionsPerUnit) || other.portionsPerUnit == _this.portionsPerUnit)&&(identical(other.watt, _this.watt) || other.watt == _this.watt)&&(identical(other.cookMinutes, _this.cookMinutes) || other.cookMinutes == _this.cookMinutes)&&(identical(other.warmWatt, _this.warmWatt) || other.warmWatt == _this.warmWatt)&&(identical(other.warmMinutes, _this.warmMinutes) || other.warmMinutes == _this.warmMinutes)&&(identical(other.portionsPerCook, _this.portionsPerCook) || other.portionsPerCook == _this.portionsPerCook)&&(identical(other.includedInRent, _this.includedInRent) || other.includedInRent == _this.includedInRent)&&(identical(other.monthlyQuota, _this.monthlyQuota) || other.monthlyQuota == _this.monthlyQuota));
}


@override
int get hashCode {
  final _this = this as ConsumableView;
  return Object.hash(runtimeType,_this.id,_this.name,_this.kind,_this.unitLabel,_this.lastPrice,_this.portionsPerUnit,_this.watt,_this.cookMinutes,_this.warmWatt,_this.warmMinutes,_this.portionsPerCook,_this.includedInRent,_this.monthlyQuota);
}

@override
String toString() {
  final _this = this as ConsumableView;
  return 'ConsumableView(id: ${_this.id}, name: ${_this.name}, kind: ${_this.kind}, unitLabel: ${_this.unitLabel}, lastPrice: ${_this.lastPrice}, portionsPerUnit: ${_this.portionsPerUnit}, watt: ${_this.watt}, cookMinutes: ${_this.cookMinutes}, warmWatt: ${_this.warmWatt}, warmMinutes: ${_this.warmMinutes}, portionsPerCook: ${_this.portionsPerCook}, includedInRent: ${_this.includedInRent}, monthlyQuota: ${_this.monthlyQuota})';
}


}

/// @nodoc
abstract mixin class $ConsumableViewCopyWith<$Res>  {
  factory $ConsumableViewCopyWith(ConsumableView value, $Res Function(ConsumableView) _then) = _$ConsumableViewCopyWithImpl;
@useResult
$Res call({
 String id, String name, ConsumableKind kind, String unitLabel, int lastPrice, int? portionsPerUnit, int? watt, int? cookMinutes, int warmWatt, int warmMinutes, int? portionsPerCook, bool includedInRent, int? monthlyQuota
});




}
/// @nodoc
class _$ConsumableViewCopyWithImpl<$Res>
    implements $ConsumableViewCopyWith<$Res> {
  _$ConsumableViewCopyWithImpl(this._self, this._then);

  final ConsumableView _self;
  final $Res Function(ConsumableView) _then;

/// Create a copy of ConsumableView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? kind = null,Object? unitLabel = null,Object? lastPrice = null,Object? portionsPerUnit = freezed,Object? watt = freezed,Object? cookMinutes = freezed,Object? warmWatt = null,Object? warmMinutes = null,Object? portionsPerCook = freezed,Object? includedInRent = null,Object? monthlyQuota = freezed,}) {
  return _then(ConsumableView(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as ConsumableKind,unitLabel: null == unitLabel ? _self.unitLabel : unitLabel // ignore: cast_nullable_to_non_nullable
as String,lastPrice: null == lastPrice ? _self.lastPrice : lastPrice // ignore: cast_nullable_to_non_nullable
as int,portionsPerUnit: freezed == portionsPerUnit ? _self.portionsPerUnit : portionsPerUnit // ignore: cast_nullable_to_non_nullable
as int?,watt: freezed == watt ? _self.watt : watt // ignore: cast_nullable_to_non_nullable
as int?,cookMinutes: freezed == cookMinutes ? _self.cookMinutes : cookMinutes // ignore: cast_nullable_to_non_nullable
as int?,warmWatt: null == warmWatt ? _self.warmWatt : warmWatt // ignore: cast_nullable_to_non_nullable
as int,warmMinutes: null == warmMinutes ? _self.warmMinutes : warmMinutes // ignore: cast_nullable_to_non_nullable
as int,portionsPerCook: freezed == portionsPerCook ? _self.portionsPerCook : portionsPerCook // ignore: cast_nullable_to_non_nullable
as int?,includedInRent: null == includedInRent ? _self.includedInRent : includedInRent // ignore: cast_nullable_to_non_nullable
as bool,monthlyQuota: freezed == monthlyQuota ? _self.monthlyQuota : monthlyQuota // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [ConsumableView].
extension ConsumableViewPatterns on ConsumableView {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ConsumableView value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ConsumableView() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ConsumableView value)  $default,){
final _that = this;
switch (_that) {
case _ConsumableView():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ConsumableView value)?  $default,){
final _that = this;
switch (_that) {
case _ConsumableView() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  ConsumableKind kind,  String unitLabel,  int lastPrice,  int? portionsPerUnit,  int? watt,  int? cookMinutes,  int warmWatt,  int warmMinutes,  int? portionsPerCook,  bool includedInRent,  int? monthlyQuota)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ConsumableView() when $default != null:
return $default(_that.id,_that.name,_that.kind,_that.unitLabel,_that.lastPrice,_that.portionsPerUnit,_that.watt,_that.cookMinutes,_that.warmWatt,_that.warmMinutes,_that.portionsPerCook,_that.includedInRent,_that.monthlyQuota);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  ConsumableKind kind,  String unitLabel,  int lastPrice,  int? portionsPerUnit,  int? watt,  int? cookMinutes,  int warmWatt,  int warmMinutes,  int? portionsPerCook,  bool includedInRent,  int? monthlyQuota)  $default,) {final _that = this;
switch (_that) {
case _ConsumableView():
return $default(_that.id,_that.name,_that.kind,_that.unitLabel,_that.lastPrice,_that.portionsPerUnit,_that.watt,_that.cookMinutes,_that.warmWatt,_that.warmMinutes,_that.portionsPerCook,_that.includedInRent,_that.monthlyQuota);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  ConsumableKind kind,  String unitLabel,  int lastPrice,  int? portionsPerUnit,  int? watt,  int? cookMinutes,  int warmWatt,  int warmMinutes,  int? portionsPerCook,  bool includedInRent,  int? monthlyQuota)?  $default,) {final _that = this;
switch (_that) {
case _ConsumableView() when $default != null:
return $default(_that.id,_that.name,_that.kind,_that.unitLabel,_that.lastPrice,_that.portionsPerUnit,_that.watt,_that.cookMinutes,_that.warmWatt,_that.warmMinutes,_that.portionsPerCook,_that.includedInRent,_that.monthlyQuota);case _:
  return null;

}
}

}

/// @nodoc


class _ConsumableView extends ConsumableView {
  const _ConsumableView({required this.id, required this.name, required this.kind, this.unitLabel = '', this.lastPrice = 0, this.portionsPerUnit, this.watt, this.cookMinutes, this.warmWatt = 0, this.warmMinutes = 0, this.portionsPerCook, this.includedInRent = false, this.monthlyQuota}): super._();
  

@override final  String id;
@override final  String name;
@override final  ConsumableKind kind;
/// "tabung", "jerigen"; kosong untuk alat.
@override@JsonKey() final  String unitLabel;
@override@JsonKey() final  int lastPrice;
@override final  int? portionsPerUnit;
@override final  int? watt;
@override final  int? cookMinutes;
@override@JsonKey() final  int warmWatt;
@override@JsonKey() final  int warmMinutes;
@override final  int? portionsPerCook;
/// Sudah dibayar lewat sewa: biaya per porsinya 0.
@override@JsonKey() final  bool includedInRent;
/// Jatah per bulan dalam sewa (unit beli untuk gas/minyak, kWh untuk alat). Null = tanpa batas.
@override final  int? monthlyQuota;

/// Create a copy of ConsumableView
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ConsumableViewCopyWith<_ConsumableView> get copyWith => __$ConsumableViewCopyWithImpl<_ConsumableView>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ConsumableView&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.unitLabel, unitLabel) || other.unitLabel == unitLabel)&&(identical(other.lastPrice, lastPrice) || other.lastPrice == lastPrice)&&(identical(other.portionsPerUnit, portionsPerUnit) || other.portionsPerUnit == portionsPerUnit)&&(identical(other.watt, watt) || other.watt == watt)&&(identical(other.cookMinutes, cookMinutes) || other.cookMinutes == cookMinutes)&&(identical(other.warmWatt, warmWatt) || other.warmWatt == warmWatt)&&(identical(other.warmMinutes, warmMinutes) || other.warmMinutes == warmMinutes)&&(identical(other.portionsPerCook, portionsPerCook) || other.portionsPerCook == portionsPerCook)&&(identical(other.includedInRent, includedInRent) || other.includedInRent == includedInRent)&&(identical(other.monthlyQuota, monthlyQuota) || other.monthlyQuota == monthlyQuota));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,name,kind,unitLabel,lastPrice,portionsPerUnit,watt,cookMinutes,warmWatt,warmMinutes,portionsPerCook,includedInRent,monthlyQuota);
}

@override
String toString() {
    return 'ConsumableView(id: $id, name: $name, kind: $kind, unitLabel: $unitLabel, lastPrice: $lastPrice, portionsPerUnit: $portionsPerUnit, watt: $watt, cookMinutes: $cookMinutes, warmWatt: $warmWatt, warmMinutes: $warmMinutes, portionsPerCook: $portionsPerCook, includedInRent: $includedInRent, monthlyQuota: $monthlyQuota)';
}


}

/// @nodoc
abstract mixin class _$ConsumableViewCopyWith<$Res> implements $ConsumableViewCopyWith<$Res> {
  factory _$ConsumableViewCopyWith(_ConsumableView value, $Res Function(_ConsumableView) _then) = __$ConsumableViewCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, ConsumableKind kind, String unitLabel, int lastPrice, int? portionsPerUnit, int? watt, int? cookMinutes, int warmWatt, int warmMinutes, int? portionsPerCook, bool includedInRent, int? monthlyQuota
});




}
/// @nodoc
class __$ConsumableViewCopyWithImpl<$Res>
    implements _$ConsumableViewCopyWith<$Res> {
  __$ConsumableViewCopyWithImpl(this._self, this._then);

  final _ConsumableView _self;
  final $Res Function(_ConsumableView) _then;

/// Create a copy of ConsumableView
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? kind = null,Object? unitLabel = null,Object? lastPrice = null,Object? portionsPerUnit = freezed,Object? watt = freezed,Object? cookMinutes = freezed,Object? warmWatt = null,Object? warmMinutes = null,Object? portionsPerCook = freezed,Object? includedInRent = null,Object? monthlyQuota = freezed,}) {
  return _then(_ConsumableView(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as ConsumableKind,unitLabel: null == unitLabel ? _self.unitLabel : unitLabel // ignore: cast_nullable_to_non_nullable
as String,lastPrice: null == lastPrice ? _self.lastPrice : lastPrice // ignore: cast_nullable_to_non_nullable
as int,portionsPerUnit: freezed == portionsPerUnit ? _self.portionsPerUnit : portionsPerUnit // ignore: cast_nullable_to_non_nullable
as int?,watt: freezed == watt ? _self.watt : watt // ignore: cast_nullable_to_non_nullable
as int?,cookMinutes: freezed == cookMinutes ? _self.cookMinutes : cookMinutes // ignore: cast_nullable_to_non_nullable
as int?,warmWatt: null == warmWatt ? _self.warmWatt : warmWatt // ignore: cast_nullable_to_non_nullable
as int,warmMinutes: null == warmMinutes ? _self.warmMinutes : warmMinutes // ignore: cast_nullable_to_non_nullable
as int,portionsPerCook: freezed == portionsPerCook ? _self.portionsPerCook : portionsPerCook // ignore: cast_nullable_to_non_nullable
as int?,includedInRent: null == includedInRent ? _self.includedInRent : includedInRent // ignore: cast_nullable_to_non_nullable
as bool,monthlyQuota: freezed == monthlyQuota ? _self.monthlyQuota : monthlyQuota // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

/// @nodoc
mixin _$DirectCost {

 String get name; int get costPerPortion;
/// Create a copy of DirectCost
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DirectCostCopyWith<DirectCost> get copyWith => _$DirectCostCopyWithImpl<DirectCost>(this as DirectCost, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as DirectCost;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DirectCost&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.costPerPortion, _this.costPerPortion) || other.costPerPortion == _this.costPerPortion));
}


@override
int get hashCode {
  final _this = this as DirectCost;
  return Object.hash(runtimeType,_this.name,_this.costPerPortion);
}

@override
String toString() {
  final _this = this as DirectCost;
  return 'DirectCost(name: ${_this.name}, costPerPortion: ${_this.costPerPortion})';
}


}

/// @nodoc
abstract mixin class $DirectCostCopyWith<$Res>  {
  factory $DirectCostCopyWith(DirectCost value, $Res Function(DirectCost) _then) = _$DirectCostCopyWithImpl;
@useResult
$Res call({
 String name, int costPerPortion
});




}
/// @nodoc
class _$DirectCostCopyWithImpl<$Res>
    implements $DirectCostCopyWith<$Res> {
  _$DirectCostCopyWithImpl(this._self, this._then);

  final DirectCost _self;
  final $Res Function(DirectCost) _then;

/// Create a copy of DirectCost
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? costPerPortion = null,}) {
  return _then(DirectCost(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,costPerPortion: null == costPerPortion ? _self.costPerPortion : costPerPortion // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [DirectCost].
extension DirectCostPatterns on DirectCost {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DirectCost value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DirectCost() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DirectCost value)  $default,){
final _that = this;
switch (_that) {
case _DirectCost():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DirectCost value)?  $default,){
final _that = this;
switch (_that) {
case _DirectCost() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String name,  int costPerPortion)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DirectCost() when $default != null:
return $default(_that.name,_that.costPerPortion);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String name,  int costPerPortion)  $default,) {final _that = this;
switch (_that) {
case _DirectCost():
return $default(_that.name,_that.costPerPortion);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String name,  int costPerPortion)?  $default,) {final _that = this;
switch (_that) {
case _DirectCost() when $default != null:
return $default(_that.name,_that.costPerPortion);case _:
  return null;

}
}

}

/// @nodoc


class _DirectCost implements DirectCost {
  const _DirectCost({required this.name, required this.costPerPortion});
  

@override final  String name;
@override final  int costPerPortion;

/// Create a copy of DirectCost
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DirectCostCopyWith<_DirectCost> get copyWith => __$DirectCostCopyWithImpl<_DirectCost>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _DirectCost&&(identical(other.name, name) || other.name == name)&&(identical(other.costPerPortion, costPerPortion) || other.costPerPortion == costPerPortion));
}


@override
int get hashCode {
    return Object.hash(runtimeType,name,costPerPortion);
}

@override
String toString() {
    return 'DirectCost(name: $name, costPerPortion: $costPerPortion)';
}


}

/// @nodoc
abstract mixin class _$DirectCostCopyWith<$Res> implements $DirectCostCopyWith<$Res> {
  factory _$DirectCostCopyWith(_DirectCost value, $Res Function(_DirectCost) _then) = __$DirectCostCopyWithImpl;
@override @useResult
$Res call({
 String name, int costPerPortion
});




}
/// @nodoc
class __$DirectCostCopyWithImpl<$Res>
    implements _$DirectCostCopyWith<$Res> {
  __$DirectCostCopyWithImpl(this._self, this._then);

  final _DirectCost _self;
  final $Res Function(_DirectCost) _then;

/// Create a copy of DirectCost
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,Object? costPerPortion = null,}) {
  return _then(_DirectCost(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,costPerPortion: null == costPerPortion ? _self.costPerPortion : costPerPortion // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
mixin _$ConsumableLink {

 String get consumableId; int get weight;
/// Create a copy of ConsumableLink
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ConsumableLinkCopyWith<ConsumableLink> get copyWith => _$ConsumableLinkCopyWithImpl<ConsumableLink>(this as ConsumableLink, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ConsumableLink;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ConsumableLink&&(identical(other.consumableId, _this.consumableId) || other.consumableId == _this.consumableId)&&(identical(other.weight, _this.weight) || other.weight == _this.weight));
}


@override
int get hashCode {
  final _this = this as ConsumableLink;
  return Object.hash(runtimeType,_this.consumableId,_this.weight);
}

@override
String toString() {
  final _this = this as ConsumableLink;
  return 'ConsumableLink(consumableId: ${_this.consumableId}, weight: ${_this.weight})';
}


}

/// @nodoc
abstract mixin class $ConsumableLinkCopyWith<$Res>  {
  factory $ConsumableLinkCopyWith(ConsumableLink value, $Res Function(ConsumableLink) _then) = _$ConsumableLinkCopyWithImpl;
@useResult
$Res call({
 String consumableId, int weight
});




}
/// @nodoc
class _$ConsumableLinkCopyWithImpl<$Res>
    implements $ConsumableLinkCopyWith<$Res> {
  _$ConsumableLinkCopyWithImpl(this._self, this._then);

  final ConsumableLink _self;
  final $Res Function(ConsumableLink) _then;

/// Create a copy of ConsumableLink
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? consumableId = null,Object? weight = null,}) {
  return _then(ConsumableLink(
consumableId: null == consumableId ? _self.consumableId : consumableId // ignore: cast_nullable_to_non_nullable
as String,weight: null == weight ? _self.weight : weight // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [ConsumableLink].
extension ConsumableLinkPatterns on ConsumableLink {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ConsumableLink value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ConsumableLink() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ConsumableLink value)  $default,){
final _that = this;
switch (_that) {
case _ConsumableLink():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ConsumableLink value)?  $default,){
final _that = this;
switch (_that) {
case _ConsumableLink() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String consumableId,  int weight)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ConsumableLink() when $default != null:
return $default(_that.consumableId,_that.weight);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String consumableId,  int weight)  $default,) {final _that = this;
switch (_that) {
case _ConsumableLink():
return $default(_that.consumableId,_that.weight);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String consumableId,  int weight)?  $default,) {final _that = this;
switch (_that) {
case _ConsumableLink() when $default != null:
return $default(_that.consumableId,_that.weight);case _:
  return null;

}
}

}

/// @nodoc


class _ConsumableLink implements ConsumableLink {
  const _ConsumableLink({required this.consumableId, this.weight = 1});
  

@override final  String consumableId;
@override@JsonKey() final  int weight;

/// Create a copy of ConsumableLink
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ConsumableLinkCopyWith<_ConsumableLink> get copyWith => __$ConsumableLinkCopyWithImpl<_ConsumableLink>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ConsumableLink&&(identical(other.consumableId, consumableId) || other.consumableId == consumableId)&&(identical(other.weight, weight) || other.weight == weight));
}


@override
int get hashCode {
    return Object.hash(runtimeType,consumableId,weight);
}

@override
String toString() {
    return 'ConsumableLink(consumableId: $consumableId, weight: $weight)';
}


}

/// @nodoc
abstract mixin class _$ConsumableLinkCopyWith<$Res> implements $ConsumableLinkCopyWith<$Res> {
  factory _$ConsumableLinkCopyWith(_ConsumableLink value, $Res Function(_ConsumableLink) _then) = __$ConsumableLinkCopyWithImpl;
@override @useResult
$Res call({
 String consumableId, int weight
});




}
/// @nodoc
class __$ConsumableLinkCopyWithImpl<$Res>
    implements _$ConsumableLinkCopyWith<$Res> {
  __$ConsumableLinkCopyWithImpl(this._self, this._then);

  final _ConsumableLink _self;
  final $Res Function(_ConsumableLink) _then;

/// Create a copy of ConsumableLink
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? consumableId = null,Object? weight = null,}) {
  return _then(_ConsumableLink(
consumableId: null == consumableId ? _self.consumableId : consumableId // ignore: cast_nullable_to_non_nullable
as String,weight: null == weight ? _self.weight : weight // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
mixin _$ProductCost {

 String get productId; List<DirectCost> get direct; List<ConsumableLink> get consumables;
/// Create a copy of ProductCost
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ProductCostCopyWith<ProductCost> get copyWith => _$ProductCostCopyWithImpl<ProductCost>(this as ProductCost, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ProductCost;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ProductCost&&(identical(other.productId, _this.productId) || other.productId == _this.productId)&&const DeepCollectionEquality().equals(other.direct, _this.direct)&&const DeepCollectionEquality().equals(other.consumables, _this.consumables));
}


@override
int get hashCode {
  final _this = this as ProductCost;
  return Object.hash(runtimeType,_this.productId,const DeepCollectionEquality().hash(_this.direct),const DeepCollectionEquality().hash(_this.consumables));
}

@override
String toString() {
  final _this = this as ProductCost;
  return 'ProductCost(productId: ${_this.productId}, direct: ${_this.direct}, consumables: ${_this.consumables})';
}


}

/// @nodoc
abstract mixin class $ProductCostCopyWith<$Res>  {
  factory $ProductCostCopyWith(ProductCost value, $Res Function(ProductCost) _then) = _$ProductCostCopyWithImpl;
@useResult
$Res call({
 String productId, List<DirectCost> direct, List<ConsumableLink> consumables
});




}
/// @nodoc
class _$ProductCostCopyWithImpl<$Res>
    implements $ProductCostCopyWith<$Res> {
  _$ProductCostCopyWithImpl(this._self, this._then);

  final ProductCost _self;
  final $Res Function(ProductCost) _then;

/// Create a copy of ProductCost
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? productId = null,Object? direct = null,Object? consumables = null,}) {
  return _then(ProductCost(
productId: null == productId ? _self.productId : productId // ignore: cast_nullable_to_non_nullable
as String,direct: null == direct ? _self.direct : direct // ignore: cast_nullable_to_non_nullable
as List<DirectCost>,consumables: null == consumables ? _self.consumables : consumables // ignore: cast_nullable_to_non_nullable
as List<ConsumableLink>,
  ));
}

}


/// Adds pattern-matching-related methods to [ProductCost].
extension ProductCostPatterns on ProductCost {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ProductCost value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ProductCost() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ProductCost value)  $default,){
final _that = this;
switch (_that) {
case _ProductCost():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ProductCost value)?  $default,){
final _that = this;
switch (_that) {
case _ProductCost() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String productId,  List<DirectCost> direct,  List<ConsumableLink> consumables)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ProductCost() when $default != null:
return $default(_that.productId,_that.direct,_that.consumables);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String productId,  List<DirectCost> direct,  List<ConsumableLink> consumables)  $default,) {final _that = this;
switch (_that) {
case _ProductCost():
return $default(_that.productId,_that.direct,_that.consumables);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String productId,  List<DirectCost> direct,  List<ConsumableLink> consumables)?  $default,) {final _that = this;
switch (_that) {
case _ProductCost() when $default != null:
return $default(_that.productId,_that.direct,_that.consumables);case _:
  return null;

}
}

}

/// @nodoc


class _ProductCost extends ProductCost {
  const _ProductCost({required this.productId,  List<DirectCost> direct = const <DirectCost>[],  List<ConsumableLink> consumables = const <ConsumableLink>[]}): _direct = direct,_consumables = consumables,super._();
  

@override final  String productId;
 final  List<DirectCost> _direct;
@override@JsonKey() List<DirectCost> get direct {
  if (_direct is EqualUnmodifiableListView) return _direct;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_direct);
}

 final  List<ConsumableLink> _consumables;
@override@JsonKey() List<ConsumableLink> get consumables {
  if (_consumables is EqualUnmodifiableListView) return _consumables;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_consumables);
}


/// Create a copy of ProductCost
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ProductCostCopyWith<_ProductCost> get copyWith => __$ProductCostCopyWithImpl<_ProductCost>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ProductCost&&(identical(other.productId, productId) || other.productId == productId)&&const DeepCollectionEquality().equals(other.direct, _direct)&&const DeepCollectionEquality().equals(other.consumables, _consumables));
}


@override
int get hashCode {
    return Object.hash(runtimeType,productId,const DeepCollectionEquality().hash(_direct),const DeepCollectionEquality().hash(_consumables));
}

@override
String toString() {
    return 'ProductCost(productId: $productId, direct: $direct, consumables: $consumables)';
}


}

/// @nodoc
abstract mixin class _$ProductCostCopyWith<$Res> implements $ProductCostCopyWith<$Res> {
  factory _$ProductCostCopyWith(_ProductCost value, $Res Function(_ProductCost) _then) = __$ProductCostCopyWithImpl;
@override @useResult
$Res call({
 String productId, List<DirectCost> direct, List<ConsumableLink> consumables
});




}
/// @nodoc
class __$ProductCostCopyWithImpl<$Res>
    implements _$ProductCostCopyWith<$Res> {
  __$ProductCostCopyWithImpl(this._self, this._then);

  final _ProductCost _self;
  final $Res Function(_ProductCost) _then;

/// Create a copy of ProductCost
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? productId = null,Object? direct = null,Object? consumables = null,}) {
  return _then(_ProductCost(
productId: null == productId ? _self.productId : productId // ignore: cast_nullable_to_non_nullable
as String,direct: null == direct ? _self._direct : direct // ignore: cast_nullable_to_non_nullable
as List<DirectCost>,consumables: null == consumables ? _self._consumables : consumables // ignore: cast_nullable_to_non_nullable
as List<ConsumableLink>,
  ));
}


}

// dart format on
