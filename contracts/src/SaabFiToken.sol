// SPDX-License-Identifier: GPL-3.0-only
pragma solidity 0.8.36;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {ERC20Burnable} from "@openzeppelin/contracts/token/ERC20/extensions/ERC20Burnable.sol";
import {ERC20Capped} from "@openzeppelin/contracts/token/ERC20/extensions/ERC20Capped.sol";
import {ERC20Permit} from "@openzeppelin/contracts/token/ERC20/extensions/ERC20Permit.sol";

/**
 * @title SaabFiToken
 * @author 0xjoma.base.eth
 * @notice Fixed-supply utility token for the SaabFi ecosystem.
 * @dev The complete supply is minted once during construction. The contract has
 * no owner, administrator, external mint function, proxy, or upgrade mechanism.
 * @custom:security-contact security@saabfi.com
 */
contract SaabFiToken is ERC20, ERC20Burnable, ERC20Capped, ERC20Permit {
    /// @notice Maximum and initial supply: one billion SAABFI with 18 decimals.
    uint256 public constant MAX_SUPPLY = 1_000_000_000 ether;

    /**
     * @param initialHolder Address receiving the complete fixed supply.
     * @dev Reverts with ERC20InvalidReceiver if initialHolder is the zero address.
     */
    constructor(address initialHolder) ERC20("SaabFi", "SAABFI") ERC20Capped(MAX_SUPPLY) ERC20Permit("SaabFi") {
        _mint(initialHolder, MAX_SUPPLY);
    }

    /// @inheritdoc ERC20
    function _update(address from, address to, uint256 value) internal override(ERC20, ERC20Capped) {
        super._update(from, to, value);
    }
}
