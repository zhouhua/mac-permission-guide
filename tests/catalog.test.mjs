import { readFileSync } from 'node:fs'
import { expect, it } from 'vitest'
import { permissionKinds } from '../react/permissions'

it('keeps native IDs, Rust discriminants and React labels aligned', () => {
  const file = path => readFileSync(new URL(path, import.meta.url), 'utf8')
  const header = file('../native/PermissionGuide.h').split('} MPGPermission;')[0]
  const rust = file('../src/lib.rs').split('pub enum Permission {')[1].split('}')[0]
  const pairs = (text, pattern) => [...text.matchAll(pattern)].map(([, name, id]) => [name, Number(id)])
  const ids = pairs(header, /MPG(\w+) = (\d+),/g)
  expect(pairs(rust, /(\w+) = (\d+),/g)).toEqual(ids)
  expect(ids).toEqual([['ScreenRecording', 0], ['Accessibility', 1], ['InputMonitoring', 2], ['FullDiskAccess', 3]])
  expect(ids.map(([name]) => name[0].toLowerCase() + name.slice(1)).sort())
    .toEqual([...permissionKinds].sort())
})
