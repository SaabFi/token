// SPDX-License-Identifier: GPL-3.0-only
pragma solidity 0.8.36;

import {DeploySaabFiTokenBase} from "../shared/DeploySaabFiTokenBase.s.sol";

/// @title DeploySaabFiTokenTestnet
/// @notice Deploys SAABFI to Base Sepolia for integration testing.
contract DeploySaabFiTokenTestnet is DeploySaabFiTokenBase {
    uint256 internal constant BASE_SEPOLIA_CHAIN_ID = 84532;

    function _expectedChainId() internal pure override returns (uint256) {
        return BASE_SEPOLIA_CHAIN_ID;
    }
}
