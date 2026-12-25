# String escape for c/++
========================

Escape the string that can be use in c/c++


## Installation

    npm install @harold4/string-escape-for-cpp

## Usage

	var escapeCpp = require('@harold4/string-escape-for-cpp');

	escapeCpp('say "é"\n');                            // say \"\303\251\"\n
	escapeCpp('say "é"\n', {escapeNonAscii: false});   // say \"é\"\n

The result does not include the surrounding quotes. Non-string input is returned unchanged.

Bytes without a short escape are written as 3-digit octal (`\303`), because a
C/C++ `\x` escape would also consume the hex digits that follow it.

#### Options

- `encoding` (default `'utf-8'`): Node.js encoding used to convert the string to bytes.
- `escapeNonAscii` (default `true`): if `false`, non-ASCII characters are kept as they are
  (except the no-break space, which is always escaped). Save the C/C++ source in the matching encoding.

#### grunt

	var escapeCpp = require('@harold4/string-escape-for-cpp');
	
	grunt.initConfig({
	    ...
	    copy: {
	        escape: {
	            src: 'dist/index.html', dest: 'dist/index.escaped.html', options: {process: escapeCpp}
	        }
	    },
	    ...
	});
	
	...
	grunt.loadNpmTasks('grunt-contrib-copy');
  
  
## Tests

  `npm test`

## Releasing

Releases are published by hand from a terminal. Requirements: PowerShell 7+, npm, git,
and push access to the repository.

1. Commit everything on `master`.
2. Log in to npm if needed: `npm login` (check with `npm whoami`).
3. Run the release script:

       pwsh scripts/release.ps1

4. Choose the version bump (`patch`, `minor` or `major`) and confirm.
5. Complete the two-factor authentication when npm asks for it.

The script runs the tests, bumps and commits the version, publishes to npm, then pushes
`master` and the `v<version>` tag. If the version in `package.json` is not on npm yet, it is
published without a bump. After a failure, fix the cause and run the script again: it
continues the same release.

Options:

- `-Bump patch|minor|major`: do not ask for the version bump.
- `-Yes`: do not ask for confirmation (npm still asks for 2FA). Needs `-Bump` when a bump is due.
- `-DryRun`: only run the checks and tests, and print the plan. Needs `-Bump` when a bump is due.

Example: `pwsh scripts/release.ps1 -Bump minor -DryRun`
