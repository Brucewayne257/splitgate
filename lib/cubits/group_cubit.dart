import 'dart:async';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../models/models.dart';

abstract class GroupState extends Equatable {
  @override
  List<Object?> get props => [];
}

class GroupLoading extends GroupState {}

class GroupLoaded extends GroupState {
  final List<GroupModel> groups;
  GroupLoaded(this.groups);
  @override
  List<Object?> get props => [groups];
}

class GroupError extends GroupState {
  final String message;
  GroupError(this.message);
  @override
  List<Object?> get props => [message];
}

class GroupCubit extends Cubit<GroupState> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  StreamSubscription? _sub;

  GroupCubit() : super(GroupLoading());

  void watchUserGroups(String userEmail) {
    _sub?.cancel();
    emit(GroupLoading());
    final cleanEmail = userEmail.toLowerCase().trim();

    _sub = _db
        .collection('groups')
        .where('memberEmails', arrayContains: cleanEmail)
        .snapshots()
        .listen(
      (snap) {
        final groups = snap.docs.map(GroupModel.fromDoc).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        emit(GroupLoaded(groups));
      },
      onError: (e) => emit(GroupError(e.toString())),
    );
  }

  Future<GroupModel> createGroup({
    required String groupName,
    required String creatorName,
    required String creatorEmail,
    String? customPasscode,
    DateTime? deadline,
    double budgetLimit = 0.0,
    List<GroupMember> initialMembers = const [],
  }) async {
    final rng = Random();
    final flightCode = 'SG-${1000 + rng.nextInt(8999)}';
    final passcode = (customPasscode != null && customPasscode.trim().isNotEmpty)
        ? customPasscode.trim()
        : '${1000 + rng.nextInt(8999)}';
    final gates = ['A1', 'A4', 'B2', 'B7', 'C3', 'D5'];
    final gate = 'GATE ${gates[rng.nextInt(gates.length)]}';

    final cleanCreatorEmail = creatorEmail.toLowerCase().trim();
    final allMembers = <String, GroupMember>{
      cleanCreatorEmail: GroupMember(email: cleanCreatorEmail, name: creatorName),
    };

    for (final m in initialMembers) {
      if (m.email.isNotEmpty) {
        allMembers[m.email.toLowerCase()] = m;
      }
    }

    final membersList = allMembers.values.toList();
    final group = GroupModel(
      id: '',
      name: groupName.trim(),
      flightCode: flightCode,
      gate: gate,
      passcode: passcode,
      createdByEmail: cleanCreatorEmail,
      members: membersList,
      memberEmails: membersList.map((e) => e.email).toList(),
      createdAt: DateTime.now(),
      deadline: deadline,
      budgetLimit: budgetLimit,
    );

    final ref = await _db.collection('groups').add(group.toMap());
    return GroupModel(
      id: ref.id,
      name: group.name,
      flightCode: group.flightCode,
      gate: group.gate,
      passcode: group.passcode,
      createdByEmail: group.createdByEmail,
      members: group.members,
      memberEmails: group.memberEmails,
      createdAt: group.createdAt,
      deadline: group.deadline,
      budgetLimit: group.budgetLimit,
    );
  }

  /// Allows any passenger to self-board a flight using Flight ID + Passcode.
  /// Returns null on success, or an error string if invalid.
  Future<String?> joinGroupByCode({
    required String flightCode,
    required String passcode,
    required String userName,
    required String userEmail,
  }) async {
    final normalizedCode = flightCode.trim().toUpperCase();
    final normalizedPass = passcode.trim();
    final cleanEmail = userEmail.toLowerCase().trim();

    if (normalizedCode.isEmpty || normalizedPass.isEmpty) {
      return 'Enter both Flight ID and Boarding Passcode.';
    }

    final query = await _db
        .collection('groups')
        .where('flightCode', isEqualTo: normalizedCode)
        .limit(1)
        .get();

    if (query.docs.isEmpty) {
      return 'Flight "$normalizedCode" not found on radar.';
    }

    final doc = query.docs.first;
    final group = GroupModel.fromDoc(doc);

    if (group.passcode != normalizedPass) {
      return 'Incorrect boarding passcode for $normalizedCode.';
    }

    if (group.memberEmails.contains(cleanEmail)) {
      return 'You are already boarded on ${group.name}.';
    }

    final updatedMembers = [
      ...group.members,
      GroupMember(email: cleanEmail, name: userName.trim()),
    ];

    await _db.collection('groups').doc(group.id).update({
      'members': updatedMembers.map((m) => m.toMap()).toList(),
      'memberEmails': updatedMembers.map((m) => m.email).toList(),
    });

    return null;
  }

  Future<void> addMemberToGroup({
    required GroupModel group,
    required String memberName,
    required String memberEmail,
  }) async {
    final cleanEmail = memberEmail.toLowerCase().trim();
    if (group.memberEmails.contains(cleanEmail)) return;

    final updatedMembers = [
      ...group.members,
      GroupMember(email: cleanEmail, name: memberName.trim()),
    ];

    await _db.collection('groups').doc(group.id).update({
      'members': updatedMembers.map((m) => m.toMap()).toList(),
      'memberEmails': updatedMembers.map((m) => m.email).toList(),
    });
  }

  Future<void> updateGroupDeadline(String groupId, DateTime? deadline) async {
    await _db.collection('groups').doc(groupId).update({
      'deadline': deadline != null ? Timestamp.fromDate(deadline) : null,
    });
  }

  @override
  Future<void> close() {
    _sub?.cancel();
    return super.close();
  }
}