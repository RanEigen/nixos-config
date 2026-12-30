# 补齐安装文档的索引元数据；不替换程序、不删手册，不修改上游源码。
# 上游补齐元数据后脚本会拒绝重复修复，届时移除对应 companion 包。
{ pkgs }:
{
  man =
    package: entries:
    pkgs.runCommand "${package.pname}-manual-index-metadata"
      {
        nativeBuildInputs = [ pkgs.python3 ];
        meta.priority = (package.meta.priority or pkgs.lib.meta.defaultPriority) - 1;
      }
      ''
        python ${../scripts/fix-documentation-index.py} man ${package} "$out" \
          ${pkgs.writeText "manual-index-entries.json" (builtins.toJSON entries)}
      '';
  gawkInfo =
    pkgs.runCommand "gawk-info-index-metadata"
      {
        nativeBuildInputs = [ pkgs.python3 ];
        meta.priority = -1;
      }
      ''
        python ${../scripts/fix-documentation-index.py} info ${pkgs.gawk.info} "$out"
      '';
}
