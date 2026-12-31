import test from 'node:test';
import assert from 'node:assert/strict';
import { canAccessAction, isLinkedParentChild, matchesTeacherAssignment } from './access-policy.js';

test('administrator cannot invoke teacher-only actions', () => {
  assert.equal(canAccessAction('admin', 'students.list'), true);
  assert.equal(canAccessAction('admin', 'teacher.students.list'), false);
  assert.equal(canAccessAction('admin', 'teacher.marks.create'), false);
});

test('teacher can invoke assigned-teacher API family, not administrator actions', () => {
  assert.equal(canAccessAction('teacher', 'teacher.students.list'), true);
  assert.equal(canAccessAction('teacher', 'teacher.marks.create'), true);
  assert.equal(canAccessAction('teacher', 'students.list'), false);
  assert.equal(canAccessAction('teacher', 'admins.add'), false);
});

test('parent can invoke only parent portal actions', () => {
  for (const action of ['parent.verify', 'parent.children.list', 'parent.marks.list', 'parent.attendance.list']) {
    assert.equal(canAccessAction('parent', action), true, action);
  }
  for (const action of ['students.list', 'marks.list', 'teacher.students.list', 'nova.chat', 'admins.list']) {
    assert.equal(canAccessAction('parent', action), false, action);
  }
});

test('unknown and unauthenticated roles are denied', () => {
  assert.equal(canAccessAction(null, 'students.list'), false);
  assert.equal(canAccessAction('student', 'students.list'), false);
  assert.equal(canAccessAction('guest', 'parent.children.list'), false);
});

test('parent-child relationship requires exact authenticated UID match', () => {
  assert.equal(isLinkedParentChild('parent-1', 'parent-1'), true);
  assert.equal(isLinkedParentChild('parent-1', 'parent-2'), false);
  assert.equal(isLinkedParentChild('', 'parent-1'), false);
  assert.equal(isLinkedParentChild(null, 'parent-1'), false);
});

test('teacher assignment must be active and match class, section and subject', () => {
  const assignment = { IsActive: true, Class: '10', Section: 'A', Subject: 'Mathematics' };
  assert.equal(matchesTeacherAssignment(assignment, '10', 'A', 'mathematics'), true);
  assert.equal(matchesTeacherAssignment(assignment, '10', 'B', 'Mathematics'), false);
  assert.equal(matchesTeacherAssignment(assignment, '11', 'A', 'Mathematics'), false);
  assert.equal(matchesTeacherAssignment(assignment, '10', 'A', 'Science'), false);
  assert.equal(matchesTeacherAssignment({ ...assignment, IsActive: false }, '10', 'A', 'Mathematics'), false);
});
