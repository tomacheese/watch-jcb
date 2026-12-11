import fs from 'node:fs'
import path from 'node:path'

const ROOT = process.cwd()

function read(file: string): string {
  return fs.readFileSync(path.join(ROOT, file), 'utf8')
}

describe('pnpm のバージョン', () => {
  const packageManager = /^pnpm@(\d+\.\d+\.\d+)/.exec(
    (JSON.parse(read('package.json')) as { packageManager: string })
      .packageManager
  )?.[1]

  it('Dockerfile の pnpm イメージのタグが packageManager と一致する', () => {
    const tag =
      /^FROM ghcr\.io\/pnpm\/pnpm:(\d+\.\d+\.\d+)-alpine AS pnpm$/m.exec(
        read('Dockerfile')
      )?.[1]
    expect(packageManager).toBeDefined()
    expect(tag).toBe(packageManager)
  })

  it('devcontainer の pnpm が packageManager と一致する', () => {
    const version = /pnpm@(\d+\.\d+\.\d+)/.exec(
      read('.devcontainer/devcontainer.json')
    )?.[1]
    expect(version).toBeDefined()
    expect(version).toBe(packageManager)
  })
})
