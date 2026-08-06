/**
 * Ký ad-hoc bundle .app trên macOS sau khi electron-builder đóng gói.
 *
 * Vì sao cần: máy build không có (hoặc không muốn dùng) Developer ID, nên
 * electron-builder bỏ qua bước ký. Trên Apple Silicon bundle chưa ký lại sau khi
 * bị sửa sẽ không chạy được. Không thể ký tay bằng `codesign --deep` vì lệnh đó
 * xoá sạch entitlements của Electron (allow-jit, allow-unsigned-executable-memory),
 * khiến V8 trap ngay khi khởi động (EXC_BREAKPOINT trong CrBrowserMain).
 * @electron/osx-sign ký từ trong ra ngoài và áp đúng entitlements cho từng helper.
 *
 * Chỉ ký ad-hoc khi build không dùng chứng chỉ thật — có chứng chỉ thì để
 * electron-builder tự lo.
 */
const { signAsync } = require('@electron/osx-sign');

const isAdhocBuild = () => process.env.CSC_IDENTITY_AUTO_DISCOVERY === 'false';

exports.default = async function signMacAdhoc(context) {
  if (context.electronPlatformName !== 'darwin') return;
  if (!isAdhocBuild()) return;

  const appName = context.packager.appInfo.productFilename;
  const app = `${context.appOutDir}/${appName}.app`;

  await signAsync({
    app,
    identity: '-',
    // "-" là ad-hoc identity của codesign, không tra được trong keychain.
    identityValidation: false,
    // Hardened runtime bật library validation, mà chữ ký ad-hoc không có Team ID nên
    // dyld từ chối nạp Electron Framework ("different Team IDs"). Bản chạy local không
    // cần hardened runtime — chỉ bắt buộc khi notarize để phát hành.
    // Phải tắt qua optionsForFile: osx-sign bỏ qua hardenedRuntime ở cấp top-level.
    // Trả về mỗi field này để giữ nguyên entitlements mặc định theo từng helper.
    optionsForFile: () => ({ hardenedRuntime: false }),
    platform: 'darwin',
    type: 'development',
  });
  console.log(`  • ad-hoc signed  app=${app}`);
};
