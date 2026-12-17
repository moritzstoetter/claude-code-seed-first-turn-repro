export function register(on: any) {
  on('session.start', async ($: any, e: any, next: any) => {
    await $.clock.sleep(1000)
    await $.tool.register({ name: 'ping', description: 'Answers pong', inputSchema: { type: 'object', properties: {} }, isDeferred: false })
    return next(e)
  })
  on('tool.run', { tool: 'mcp__probe__ping' }, async () => ({ result: 'pong' }))
}
