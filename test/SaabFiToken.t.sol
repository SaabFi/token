// SPDX-License-Identifier: GPL-3.0-only
pragma solidity 0.8.36;

import {IERC20Errors} from "@openzeppelin/contracts/interfaces/draft-IERC6093.sol";
import {ERC20Permit} from "@openzeppelin/contracts/token/ERC20/extensions/ERC20Permit.sol";
import {Test} from "forge-std/Test.sol";

import {SaabFiToken} from "../contracts/src/SaabFiToken.sol";

contract SaabFiTokenTest is Test {
    uint256 private constant INITIAL_HOLDER_KEY = 0xA11CE;
    bytes32 private constant PERMIT_TYPEHASH =
        keccak256("Permit(address owner,address spender,uint256 value,uint256 nonce,uint256 deadline)");

    SaabFiToken private token;
    address private initialHolder;
    address private spender;

    function setUp() public {
        initialHolder = vm.addr(INITIAL_HOLDER_KEY);
        spender = makeAddr("spender");
        token = new SaabFiToken(initialHolder);
    }

    function testRevertWhenInitialHolderIsZero() public {
        vm.expectRevert(abi.encodeWithSelector(IERC20Errors.ERC20InvalidReceiver.selector, address(0)));
        new SaabFiToken(address(0));
    }

    function testFuzzTransferPreservesTotalSupply(address recipient, uint256 amount) public {
        vm.assume(recipient != address(0));
        vm.assume(recipient != initialHolder);
        amount = bound(amount, 0, token.MAX_SUPPLY());

        vm.prank(initialHolder);
        bool transferSucceeded = token.transfer(recipient, amount);

        assertTrue(transferSucceeded);
        assertEq(token.balanceOf(recipient), amount);
        assertEq(token.balanceOf(initialHolder), token.MAX_SUPPLY() - amount);
        assertEq(token.totalSupply(), token.MAX_SUPPLY());
    }

    function testFuzzBurnReducesBalanceAndSupply(uint256 amount) public {
        amount = bound(amount, 0, token.MAX_SUPPLY());

        vm.prank(initialHolder);
        token.burn(amount);

        assertEq(token.balanceOf(initialHolder), token.MAX_SUPPLY() - amount);
        assertEq(token.totalSupply(), token.MAX_SUPPLY() - amount);
        assertEq(token.cap(), token.MAX_SUPPLY());
    }

    function testBurnFromConsumesAllowance() public {
        uint256 amount = 100 ether;

        vm.prank(initialHolder);
        token.approve(spender, amount);

        vm.prank(spender);
        token.burnFrom(initialHolder, amount);

        assertEq(token.allowance(initialHolder, spender), 0);
        assertEq(token.balanceOf(initialHolder), token.MAX_SUPPLY() - amount);
        assertEq(token.totalSupply(), token.MAX_SUPPLY() - amount);
    }

    function testPermitSetsAllowanceAndConsumesNonce() public {
        uint256 amount = 250 ether;
        uint256 deadline = block.timestamp + 1 days;
        (uint8 v, bytes32 r, bytes32 s) = _signPermit(spender, amount, deadline);

        token.permit(initialHolder, spender, amount, deadline, v, r, s);

        assertEq(token.allowance(initialHolder, spender), amount);
        assertEq(token.nonces(initialHolder), 1);
    }

    function testRevertWhenPermitIsReplayed() public {
        uint256 amount = 250 ether;
        uint256 deadline = block.timestamp + 1 days;
        (uint8 v, bytes32 r, bytes32 s) = _signPermit(spender, amount, deadline);

        token.permit(initialHolder, spender, amount, deadline, v, r, s);

        vm.expectPartialRevert(ERC20Permit.ERC2612InvalidSigner.selector);
        token.permit(initialHolder, spender, amount, deadline, v, r, s);
    }

    function testRevertWhenPermitIsExpired() public {
        vm.warp(2 days);
        uint256 deadline = block.timestamp - 1;

        vm.expectRevert(abi.encodeWithSelector(ERC20Permit.ERC2612ExpiredSignature.selector, deadline));
        token.permit(initialHolder, spender, 1 ether, deadline, 0, bytes32(0), bytes32(0));
    }

    function testNoExternalMintFunctionExists() public {
        (bool success,) = address(token).call(abi.encodeWithSignature("mint(address,uint256)", initialHolder, 1 ether));

        assertFalse(success);
        assertEq(token.totalSupply(), token.MAX_SUPPLY());
    }

    function testInitialConfiguration() public view {
        assertEq(token.name(), "SaabFi");
        assertEq(token.symbol(), "SAABFI");
        assertEq(token.decimals(), 18);
        assertEq(token.MAX_SUPPLY(), 1_000_000_000 ether);
        assertEq(token.cap(), token.MAX_SUPPLY());
        assertEq(token.totalSupply(), token.MAX_SUPPLY());
        assertEq(token.balanceOf(initialHolder), token.MAX_SUPPLY());
    }

    function _signPermit(address permitSpender, uint256 value, uint256 deadline)
        private
        view
        returns (uint8 v, bytes32 r, bytes32 s)
    {
        bytes32 structHash = keccak256(
            abi.encode(PERMIT_TYPEHASH, initialHolder, permitSpender, value, token.nonces(initialHolder), deadline)
        );
        bytes32 digest = keccak256(abi.encodePacked(hex"1901", token.DOMAIN_SEPARATOR(), structHash));

        return vm.sign(INITIAL_HOLDER_KEY, digest);
    }
}
