"""Checks for the selection boundaries that could otherwise damage proofs."""
import unittest

from filter_dk_declarations import filter_declarations


def configuration(*names):
    return {'exclusions': [{'declaration': name, 'reason': 'test'} for name in names]}


class SelectionTests(unittest.TestCase):
    def test_multiline_declaration_and_unicode_name(self):
        before = '#REQUIRE Other.\ndef kept : Type := Other.T.\n'
        omitted = 'def {|new₁|} :\n  Type :=\n  Other.U.\n'
        after = 'def last : Type := kept.\n'
        result, removed, count = filter_declarations(
            before + omitted + after, 'Demo', configuration('Demo.new₁'))
        self.assertEqual(result, before + after)
        self.assertEqual(removed, ['Demo.new₁'])
        self.assertEqual(count, 2)

    def test_local_dependency_is_not_silently_dropped(self):
        with self.assertRaisesRegex(ValueError, 'Demo.kept depends on excluded Demo.new'):
            filter_declarations('def new : Type := X.\ndef kept : Type := new.\n',
                                'Demo', configuration('Demo.new'))

    def test_qualified_dependency_in_other_module(self):
        with self.assertRaisesRegex(ValueError, 'Other.new₁'):
            filter_declarations('def kept : Type := {|Other|}.{|new₁|}.\n',
                                'Demo', configuration('Other.new₁'))

    def test_stale_exclusion_fails(self):
        with self.assertRaisesRegex(ValueError, 'no longer matches'):
            filter_declarations('def kept : Type := X.\n', 'Demo', configuration('Demo.gone'))

    def test_required_addition_cannot_be_excluded(self):
        config = configuration('Conj.conj_transform')
        config['protected_declarations'] = ['Conj.conj_transform']
        with self.assertRaisesRegex(ValueError, 'Required declaration'):
            filter_declarations('', 'Conj', config)

    def test_empty_selection_preserves_export_byte_for_byte(self):
        text = '#REQUIRE Other.\ninjective {|τ|} : Type -> Type.\n' \
               '[x] {|τ|} x --> x.\ndef proof :\n  Other.P := Other.h.\n'
        self.assertEqual(filter_declarations(text, 'Demo', configuration())[0], text)


if __name__ == '__main__':
    unittest.main()
