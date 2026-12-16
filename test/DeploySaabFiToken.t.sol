// SPDX-License-Identifier: GPL-3.0-only
pragma solidity 0.8.36;

import {Test} from "forge-std/Test.sol";

import {SaabFiToken} from "../contracts/src/SaabFiToken.sol";
import {DeploySaabFiTokenBase} from "../script/shared/DeploySaabFiTokenBase.s.sol";
import {DeploySaabFiTokenMainnet, ISaabFiSafe} from "../script/deploy/DeploySaabFiTokenMainnet.s.sol";
import {DeploySaabFiTokenTestnet} from "../script/deploy/DeploySaabFiTokenTestnet.s.sol";

contract SafeAccountMock {
    uint256 private immutable threshold;
    address[] private owners;

    constructor(uint256 threshold_, address[] memory owners_) {
        threshold = threshold_;
        owners = owners_;
    }

    function getThreshold() external view returns (uint256) {
        return threshold;
    }

    function getOwners() external view returns (address[] memory) {
        return owners;
    }
}

contract NonSafeContract {}

contract TestnetDeployHarness is DeploySaabFiTokenTestnet {
    address private initialHolder;

    function setInitialHolder(address nextInitialHolder) external {
        initialHolder = nextInitialHolder;
    }

    function exposedValidateChainId() external view {
        _validateChainId();
    }

    function _loadInitialHolder() internal view override returns (address) {
        return initialHolder;
    }
}

contract MainnetDeployHarness is DeploySaabFiTokenMainnet {
    function exposedValidateChainId() external view {
        _validateChainId();
    }

    function exposedValidateInitialHolder(address initialHolder) external view {
        _validateInitialHolder(initialHolder);
    }
}

contract DeploySaabFiTokenScriptTest is Test {
    TestnetDeployHarness private testnetScript;
    MainnetDeployHarness private mainnetScript;

    function setUp() public {
        testnetScript = new TestnetDeployHarness();
        mainnetScript = new MainnetDeployHarness();
    }

    function testTestnetChainGuardAcceptsBaseSepolia() public {
        vm.chainId(84532);
        testnetScript.exposedValidateChainId();
    }

    function testTestnetChainGuardRejectsWrongChain() public {
        vm.chainId(8453);
        vm.expectRevert(
            abi.encodeWithSelector(
                DeploySaabFiTokenBase.DeploySaabFiToken__UnsupportedChain.selector, uint256(8453), uint256(84532)
            )
        );
        testnetScript.exposedValidateChainId();
    }

    function testMainnetChainGuardAcceptsBaseMainnet() public {
        vm.chainId(8453);
        mainnetScript.exposedValidateChainId();
    }

    function testMainnetChainGuardRejectsWrongChain() public {
        vm.chainId(84532);
        vm.expectRevert(
            abi.encodeWithSelector(
                DeploySaabFiTokenBase.DeploySaabFiToken__UnsupportedChain.selector, uint256(84532), uint256(8453)
            )
        );
        mainnetScript.exposedValidateChainId();
    }

    function testTestnetRunDeploysCompleteSupplyToInitialHolder() public {
        vm.chainId(84532);
        address initialHolder = makeAddr("testnetInitialHolder");
        testnetScript.setInitialHolder(initialHolder);

        SaabFiToken token = testnetScript.run();

        _assertDeployment(token, initialHolder);
    }

    function testRunRevertsWhenInitialHolderIsZero() public {
        vm.chainId(84532);
        testnetScript.setInitialHolder(address(0));

        vm.expectRevert(
            abi.encodeWithSelector(DeploySaabFiTokenBase.DeploySaabFiToken__InvalidInitialHolder.selector, address(0))
        );
        testnetScript.run();
    }

    function testMainnetRunDeploysCompleteSupplyToMultisignatureSafe() public {
        vm.chainId(8453);
        address safe = mainnetScript.SAABFI_SAFE();
        _mockSafe(safe, 2, 3);

        SaabFiToken token = mainnetScript.run();

        _assertDeployment(token, safe);
    }

    function testMainnetRunRevertsWhenInitialHolderIsEoa() public {
        address initialHolder = makeAddr("eoaInitialHolder");

        vm.expectRevert(
            abi.encodeWithSelector(
                DeploySaabFiTokenMainnet.DeploySaabFiTokenMainnet__InitialHolderNotContract.selector, initialHolder
            )
        );
        mainnetScript.exposedValidateInitialHolder(initialHolder);
    }

    function testMainnetRejectsUnexpectedSafeCompatibleContract() public {
        SafeAccountMock safe = _deploySafe(2, 3);
        address expectedInitialHolder = mainnetScript.SAABFI_SAFE();

        vm.expectRevert(
            abi.encodeWithSelector(
                DeploySaabFiTokenMainnet.DeploySaabFiTokenMainnet__UnexpectedInitialHolder.selector,
                address(safe),
                expectedInitialHolder
            )
        );
        mainnetScript.exposedValidateInitialHolder(address(safe));
    }

    function testMainnetRunRevertsWhenContractIsNotSafeCompatible() public {
        address initialHolder = mainnetScript.SAABFI_SAFE();
        NonSafeContract nonSafe = new NonSafeContract();
        vm.etch(initialHolder, address(nonSafe).code);

        vm.expectRevert(
            abi.encodeWithSelector(
                DeploySaabFiTokenMainnet.DeploySaabFiTokenMainnet__InvalidSafe.selector, initialHolder
            )
        );
        mainnetScript.exposedValidateInitialHolder(initialHolder);
    }

    function testMainnetRunRevertsWhenSafeThresholdIsOne() public {
        address safe = mainnetScript.SAABFI_SAFE();
        _mockSafe(safe, 1, 3);

        vm.expectRevert(
            abi.encodeWithSelector(
                DeploySaabFiTokenMainnet.DeploySaabFiTokenMainnet__UnsafeSafeConfiguration.selector,
                safe,
                uint256(1),
                uint256(3)
            )
        );
        mainnetScript.exposedValidateInitialHolder(safe);
    }

    function testMainnetRunRevertsWhenThresholdExceedsOwnerCount() public {
        address safe = mainnetScript.SAABFI_SAFE();
        _mockSafe(safe, 3, 2);

        vm.expectRevert(
            abi.encodeWithSelector(
                DeploySaabFiTokenMainnet.DeploySaabFiTokenMainnet__UnsafeSafeConfiguration.selector,
                safe,
                uint256(3),
                uint256(2)
            )
        );
        mainnetScript.exposedValidateInitialHolder(safe);
    }

    function testMainnetUsesConfirmedSaabFiSafe() public view {
        assertEq(mainnetScript.SAABFI_SAFE(), 0xbC338C6C5C246FC6114607d86B6F680b50fE91a9);
    }

    function _mockSafe(address safe, uint256 threshold, uint256 ownerCount) private {
        address[] memory owners = _owners(ownerCount);
        vm.etch(safe, hex"00");
        vm.mockCall(safe, abi.encodeWithSelector(ISaabFiSafe.getThreshold.selector), abi.encode(threshold));
        vm.mockCall(safe, abi.encodeWithSelector(ISaabFiSafe.getOwners.selector), abi.encode(owners));
    }

    function _deploySafe(uint256 threshold, uint256 ownerCount) private returns (SafeAccountMock safe) {
        safe = new SafeAccountMock(threshold, _owners(ownerCount));
    }

    function _owners(uint256 ownerCount) private returns (address[] memory owners) {
        owners = new address[](ownerCount);
        for (uint256 i = 0; i < ownerCount; ++i) {
            owners[i] = makeAddr(string.concat("safeOwner", vm.toString(i)));
        }
    }

    function _assertDeployment(SaabFiToken token, address initialHolder) private view {
        assertEq(token.name(), "SaabFi");
        assertEq(token.symbol(), "SAABFI");
        assertEq(token.decimals(), 18);
        assertEq(token.MAX_SUPPLY(), 1_000_000_000 ether);
        assertEq(token.cap(), token.MAX_SUPPLY());
        assertEq(token.totalSupply(), token.MAX_SUPPLY());
        assertEq(token.balanceOf(initialHolder), token.MAX_SUPPLY());
    }
}
