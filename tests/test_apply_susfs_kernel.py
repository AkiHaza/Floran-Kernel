import importlib.util
from pathlib import Path
import sys
import unittest


SCRIPT_PATH = (Path(__file__).resolve().parents[1] /
               ".github" / "scripts" / "apply-susfs-kernel.py")
SPEC = importlib.util.spec_from_file_location("apply_susfs_kernel", SCRIPT_PATH)
susfs = importlib.util.module_from_spec(SPEC)
sys.modules[SPEC.name] = susfs
SPEC.loader.exec_module(susfs)


class AdaptNamespaceTests(unittest.TestCase):
    def setUp(self):
        self.addition = (
            "#ifdef CONFIG_KSU_SUSFS_SUS_MOUNT\n"
            "\tif (unlikely(is_mnt_ksu_unshared))\n"
            "\t\tmnt->mnt.mnt_flags |= VFSMOUNT_MNT_FLAGS_KSU_UNSHARED_MNT;\n"
            "#endif // #ifdef CONFIG_KSU_SUSFS_SUS_MOUNT\n\n"
        )
        self.hunk = susfs.Hunk(
            "@@ -10,4 +10,9 @@ static struct mount *clone_mnt(void)\n",
            (
                " \tmnt->mnt.mnt_flags = old->mnt.mnt_flags;\n",
                " \tmnt->mnt.mnt_flags &= ~(MNT_WRITE_HOLD|MNT_MARKED|MNT_INTERNAL);\n",
                " \n",
                "+#ifdef CONFIG_KSU_SUSFS_SUS_MOUNT\n",
                "+\tif (unlikely(is_mnt_ksu_unshared))\n",
                "+\t\tmnt->mnt.mnt_flags |= VFSMOUNT_MNT_FLAGS_KSU_UNSHARED_MNT;\n",
                "+#endif // #ifdef CONFIG_KSU_SUSFS_SUS_MOUNT\n",
                "+\n",
                " \tatomic_inc(&sb->s_active);\n",
            ),
        )
        self.file_patch = susfs.FilePatch("fs/namespace.c", (self.hunk,))
        self.yaap_source = (
            "\tmnt->mnt.mnt_flags = old->mnt.mnt_flags;\n"
            "\tmnt->mnt.mnt_flags &= ~(MNT_WRITE_HOLD|MNT_MARKED|MNT_INTERNAL|MNT_UMOUNT);\n"
            "\n\tatomic_inc(&sb->s_active);\n"
        )

    def test_adapts_only_the_known_mount_flag_context(self):
        adapted = susfs.adapt_namespace(self.file_patch, self.yaap_source)

        self.assertTrue(any(
            "MNT_WRITE_HOLD|MNT_MARKED|MNT_INTERNAL|MNT_UMOUNT" in line
            for line in adapted.hunks[0].lines
        ))
        self.assertEqual(adapted.hunks[0].additions(), [self.addition])

    def test_leaves_upstream_context_unchanged(self):
        upstream_source = self.yaap_source.replace("|MNT_UMOUNT", "")

        self.assertIs(susfs.adapt_namespace(self.file_patch, upstream_source), self.file_patch)

    def test_does_not_adapt_an_unknown_mount_flag_layout(self):
        unknown_source = self.yaap_source.replace("|MNT_UMOUNT", "|MNT_CUSTOM")

        self.assertIs(susfs.adapt_namespace(self.file_patch, unknown_source), self.file_patch)

    def test_rejects_changed_patch_anchors(self):
        bad_lines = list(self.hunk.lines)
        bad_lines[-1] = " \tatomic_inc(&sb->s_other);\n"
        bad_patch = susfs.FilePatch(
            "fs/namespace.c",
            (susfs.replace(self.hunk, lines=tuple(bad_lines)),),
        )

        with self.assertRaisesRegex(susfs.PatchError, "anchors changed"):
            susfs.adapt_namespace(bad_patch, self.yaap_source)


if __name__ == "__main__":
    unittest.main()
