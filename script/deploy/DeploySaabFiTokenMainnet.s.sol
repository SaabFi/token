// SPDX-License-Identifier: GPL-3.0-only
pragma solidity 0.8.36;

import {DeploySaabFiTokenBase} from "../shared/DeploySaabFiTokenBase.s.sol";

interface ISaabFiSafe {
    function getThreshold() external view returns (uint256);

    function getOwners() external view returns (address[] memory);
}

/// @title DeploySaabFiTokenMainnet
/// @notice Deploys SAABFI to Base mainnet with the complete supply held by a multisignature Safe.
contract DeploySaabFiTokenMainnet is DeploySaabFiTokenBase {
    uint256 internal constant BASE_MAINNET_CHAIN_ID = 8453;

    /// @notice The Base mainnet Safe that receives the complete SAABFI supply.
    /// @dev This public address is part of the deployment policy and is not a secret.
    address public constant SAABFI_SAFE = 0xbC338C6C5C246FC6114607d86B6F680b50fE91a9;

    error DeploySaabFiTokenMainnet__InitialHolderNotContract(address initialHolder);
    error DeploySaabFiTokenMainnet__InvalidSafe(address initialHolder);
    error DeploySaabFiTokenMainnet__UnsafeSafeConfiguration(
        address initialHolder, uint256 threshold, uint256 ownerCount
    );
    error DeploySaabFiTokenMainnet__UnexpectedInitialHolder(address initialHolder, address expectedInitialHolder);

    function _validateInitialHolder(address initialHolder) internal view override {
        super._validateInitialHolder(initialHolder);
        if (initialHolder.code.length == 0) {
            revert DeploySaabFiTokenMainnet__InitialHolderNotContract(initialHolder);
        }

        address expectedInitialHolder = SAABFI_SAFE;
        if (initialHolder != expectedInitialHolder) {
            revert DeploySaabFiTokenMainnet__UnexpectedInitialHolder(initialHolder, expectedInitialHolder);
        }
        uint256 threshold;
        address[] memory owners;
        try ISaabFiSafe(initialHolder).getThreshold() returns (uint256 configuredThreshold) {
            threshold = configuredThreshold;
        } catch {
            revert DeploySaabFiTokenMainnet__InvalidSafe(initialHolder);
        }
        try ISaabFiSafe(initialHolder).getOwners() returns (address[] memory configuredOwners) {
            owners = configuredOwners;
        } catch {
            revert DeploySaabFiTokenMainnet__InvalidSafe(initialHolder);
        }

        uint256 ownerCount = owners.length;
        if (threshold < 2 || threshold > ownerCount) {
            revert DeploySaabFiTokenMainnet__UnsafeSafeConfiguration(initialHolder, threshold, ownerCount);
        }
    }

    /// @dev Mainnet supply custody is fixed in source and does not depend on an environment value.
    function _loadInitialHolder() internal pure override returns (address) {
        return SAABFI_SAFE;
    }

    function _expectedChainId() internal pure override returns (uint256) {
        return BASE_MAINNET_CHAIN_ID;
    }
}
