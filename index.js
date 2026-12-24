/**
 * User: Harold
 * Date: 2017.04.30.
 * @fileOverview index
 */

'use strict';

var escapeTable = {
    7: "\\a",
    8: "\\b",
    9: "\\t",
    10: "\\n",
    11: "\\v",
    12: "\\f",
    13: "\\r",
    0x22: "\\\"",
    0x27: "\\'",
    0x3F: "\\?",
    0x5C: "\\\\"
};

/**
 * Octal, not hex: "\x" consumes every following hex digit in C/C++ ("\xa9a" is
 * a single, out of range escape), while an octal escape ends after 3 digits.
 * @param {number} b
 * @return {string}
 */
function escapeByte(b) {
    if (escapeTable[b] !== undefined) return escapeTable[b];
    if (b >= 32 && b < 127) return String.fromCharCode(b);
    return "\\" + ("00" + b.toString(8)).slice(-3);
}

/**
 * @param {string} content
 * @param {string} encoding
 * @return {string}
 */
function escapeBytes(content, encoding) {
    return Array.from(Buffer.from(content, encoding), escapeByte).join('');
}

/**
 * Escape input argument
 * @param {string} content
 * @param {{encoding: string, escapeNonAscii: boolean}} [options]
 * @return {string}
 *
 * Compatible with grunt-contrib-copy
 */
function escapeCString(content, options) {
    if (typeof content !== 'string') return content;
    options = options !== null && typeof options === 'object' ? options : {};
    var encoding = typeof options.encoding === 'string' ? options.encoding : 'utf-8';
    if (options.escapeNonAscii !== false) return escapeBytes(content, encoding);
    // Keep non-ASCII characters; the invisible no-break space is still escaped
    return content.replace(/[\x00-\x7f\xa0]+/g, function (part) {
        return escapeBytes(part, encoding);
    });
}

module.exports = escapeCString;
