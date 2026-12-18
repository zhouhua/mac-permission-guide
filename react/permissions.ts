export const permissionKinds = ['screenRecording', 'accessibility', 'inputMonitoring', 'fullDiskAccess'] as const
export type PermissionKind = typeof permissionKinds[number]
