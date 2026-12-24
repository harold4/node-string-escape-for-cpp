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

