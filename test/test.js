/**
 * User: Harold
 * Date: 2017.04.30.
 * @fileOverview test
 */

'use strict';

var expect = require('chai').expect;
var escape = require('../index');

describe('#cppEscaper', function () {
    it('should return same as input (null)', function () {
        var result = escape(null);
        expect(result).to.equal(null);
    });
    it('should return same as input (undefined)', function () {
        var result = escape(undefined);
        expect(result).to.equal(undefined);
    });
    it('should return same as input (object)', function () {
        var o = {};
        var result = escape(o);
        expect(result).to.equal(o);
    });
    it('should return same as input (int)', function () {
        var result = escape(1);
        expect(result).to.equal(1);
    });
    it('should return same as input (float)', function () {
        var result = escape(3.14);
        expect(result).to.equal(3.14);
    });
    it('should return same as input (boolean)', function () {
        var result = escape(false);
        expect(result).to.equal(false);
    });

    it('should return empty string', function () {
        var result = escape('');
        expect(result).to.equal('');
    });

    it('should return same as input (no escape needed - simple)', function () {
        var s = "foo bar";
        var result = escape(s);
        expect(result).to.equal(s);
    });
    it('should return same as input (no escape needed - symbols)', function () {
        var s = "([{foo !@#$%^&* bar}])";
        var result = escape(s);
        expect(result).to.equal(s);
    });
    it('should return escaped value (diacritics)', function () {
        var s = "Árvíztűrő tükörfúrógép";
        var result = escape(s);
        expect(result).to.equal('\\303\\201rv\\303\\255zt\\305\\261r\\305\\221 t\\303\\274k\\303\\266rf\\303\\272r\\303\\263g\\303\\251p');
    });
    it('should return escaped value (binary)', function () {
        var s = "\x00\x09\n";
        var result = escape(s);
        expect(result).to.equal('\\000\\t\\n');
    });
    it('should not merge an escape with a following hex digit', function () {
        expect(escape('éa')).to.equal('\\303\\251a');
        expect(escape('\x01f')).to.equal('\\001f');
        expect(escape('\x007')).to.equal('\\0007');
    });
    it('should escape quotes, backslash, question mark and DEL', function () {
        expect(escape('"\'\\?\x7f')).to.equal('\\"\\\'\\\\\\?\\177');
    });
    it('should use the given encoding', function () {
        expect(escape('éa', {encoding: 'latin1'})).to.equal('\\351a');
    });
    it('should keep non-ASCII characters (escapeNonAscii: false)', function () {
        expect(escape('é à "😀"\n', {escapeNonAscii: false})).to.equal('é à \\"😀\\"\\n');
    });
    it('should escape no-break space (escapeNonAscii: false)', function () {
        expect(escape('a\xa0b', {escapeNonAscii: false})).to.equal('a\\302\\240b');
    });
    it('should ignore non-object options', function () {
        expect(escape('a"', null)).to.equal('a\\"');
        expect(escape('a"', 'dist/index.html')).to.equal('a\\"');
    });

});
