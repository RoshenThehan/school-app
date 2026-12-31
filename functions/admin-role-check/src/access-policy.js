export function canAccessAction(role, action) {
  if (role === 'admin') return !String(action).startsWith('teacher.');
  if (role === 'teacher') return String(action) === 'verify' || String(action).startsWith('teacher.');
  if (role === 'parent') {
    return ['verify', 'parent.verify', 'parent.children.list', 'parent.marks.list', 'parent.attendance.list'].includes(String(action));
  }
  return false;
}

export function isLinkedParentChild(recordParentUid, authenticatedUserId) {
  return typeof recordParentUid === 'string' &&
    typeof authenticatedUserId === 'string' &&
    recordParentUid.length > 0 &&
    recordParentUid === authenticatedUserId;
}

export function matchesTeacherAssignment(assignment, className, section, subject) {
  if (!assignment || assignment.IsActive !== true) return false;
  if (String(assignment.Class ?? '') !== String(className ?? '') ||
      String(assignment.Section ?? '') !== String(section ?? '')) return false;
  return !subject || String(assignment.Subject ?? '').toLowerCase() === String(subject).toLowerCase();
}
