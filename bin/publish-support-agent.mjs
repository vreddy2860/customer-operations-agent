#!/usr/bin/env node
import { readFileSync, writeFileSync } from 'node:fs';
import { spawnSync } from 'node:child_process';

// Agentforce CLI resolves authoring bundles in the default source package.
// Switch only for this command, then restore the original project configuration.
const original = readFileSync('sfdx-project.json', 'utf8');
const project = JSON.parse(original);
for (const entry of project.packageDirectories) entry.default = entry.path === 'src-support-ai';
let result;
try {
    writeFileSync('sfdx-project.json', JSON.stringify(project, null, 2) + '\n');
    result = spawnSync(process.argv[2], ['agent', 'publish', 'authoring-bundle',
        '--api-name', 'Customer_Operations_Agent', '--target-org', process.argv[3], '--skip-retrieve'],
        { stdio: 'inherit' });
} finally {
    writeFileSync('sfdx-project.json', original);
}
if (result?.error) console.error(result.error.message);
process.exitCode = result?.status ?? 1;
