// SPDX-License-Identifier: GPL-3.0-only
pragma solidity 0.8.36;

import {Script} from "forge-std/Script.sol";
import {console2} from "forge-std/console2.sol";

import {SaabFiToken} from "../../contracts/src/SaabFiToken.sol";

/**
 * @title DeploySaabFiTokenBase
 * @notice Shared deployment policy for SaabFi token network entrypoints.
 * @dev Signer custody is supplied by Forge. This script never reads a private
 * key from the environment or accepts one as a Solidity argument.
 */
abstract contract DeploySaabFiTokenBase is Script {
    uint256 internal constant EXPECTED_SUPPLY = 1_000_000_000 ether;
    bytes32 internal constant EXPECTED_NAME_HASH = keccak256("SaabFi");
    bytes32 internal constant EXPECTED_SYMBOL_HASH = keccak256("SAABFI");

    error DeploySaabFiToken__UnsupportedChain(uint256 actualChainId, uint256 expectedChainId);
    error DeploySaabFiToken__InvalidInitialHolder(address initialHolder);
    error DeploySaabFiToken__UnexpectedTokenConfiguration(address token);

    /// @notice Deploys SAABFI and assigns the complete supply to the configured initial holder.
    /// @return token The deployed SaabFi token.
    function run() external returns (SaabFiToken token) {
        _validateChainId();
        address initialHolder = _loadInitialHolder();
        _validateInitialHolder(initialHolder);

        vm.startBroadcast();
        token = new SaabFiToken(initialHolder);
        vm.stopBroadcast();

        _validateDeployment(token, initialHolder);

        console2.log("SaabFiToken:", address(token));
        console2.log("Initial holder:", initialHolder);
        console2.log("Initial supply:", token.totalSupply());
    }

    function _expectedChainId() internal view virtual returns (uint256);

    function _loadInitialHolder() internal view virtual returns (address) {
        return vm.envAddress("SAABFI_INITIAL_HOLDER");
    }

    function _validateChainId() internal view {
        uint256 expectedChainId = _expectedChainId();
        if (block.chainid != expectedChainId) {
            revert DeploySaabFiToken__UnsupportedChain(block.chainid, expectedChainId);
        }
    }

    function _validateInitialHolder(address initialHolder) internal view virtual {
        if (initialHolder == address(0)) revert DeploySaabFiToken__InvalidInitialHolder(initialHolder);
    }

    function _validateDeployment(SaabFiToken token, address initialHolder) private view {
        uint256 expectedSupply = EXPECTED_SUPPLY;
        if (
            keccak256(bytes(token.name())) != EXPECTED_NAME_HASH
                || keccak256(bytes(token.symbol())) != EXPECTED_SYMBOL_HASH || token.decimals() != 18
                || token.MAX_SUPPLY() != expectedSupply || token.cap() != expectedSupply
                || token.totalSupply() != expectedSupply || token.balanceOf(initialHolder) != expectedSupply
        ) {
            revert DeploySaabFiToken__UnexpectedTokenConfiguration(address(token));
        }
    }
}
