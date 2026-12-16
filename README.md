# SaabFi Token

SAABFI is a fixed-supply ERC-20 token on Base. Its constructor minted one
billion tokens directly to the SaabFi Safe. Holders can burn tokens, and
the contract cannot mint replacements.

## Base mainnet deployment

| Property               | Value                                                                                                                                                              |
| ---------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Network                | Base mainnet (chain ID 8453)                                                                                                                                       |
| Contract               | [`0x2968E74dbafF075EC2E478E51A2bbb9974eD916E`](https://basescan.org/address/0x2968E74dbafF075EC2E478E51A2bbb9974eD916E#code)                                       |
| Deployment transaction | [`0x84e5629d46656bec1197fd1b0c3f7ed142cbb6746ce39cc78554cfb332828c33`](https://basescan.org/tx/0x84e5629d46656bec1197fd1b0c3f7ed142cbb6746ce39cc78554cfb332828c33) |
| Deployment block       | [50,325,337](https://basescan.org/block/50325337)                                                                                                                  |
| Deployer               | [`0x9Ad916117738C6576Df3072619b4Da7ca439845f`](https://basescan.org/address/0x9Ad916117738C6576Df3072619b4Da7ca439845f)                                            |
| Initial holder         | [`0xbC338C6C5C246FC6114607d86B6F680b50fE91a9`](https://basescan.org/address/0xbC338C6C5C246FC6114607d86B6F680b50fE91a9)                                            |
| Verified source        | [Blockscout](https://base.blockscout.com/address/0x2968E74dbafF075EC2E478E51A2bbb9974eD916E?tab=contract)                                                          |

The [deployment record](https://docs.saabfi.com/saabfi-token-contract) links
the project to this contract. The Safe controls its own balance. Neither the
Safe nor the deployer has administrative rights over the token. The token has
no owner, external mint function, proxy or upgrade mechanism.

## Contract behavior

[`SaabFiToken.sol`](contracts/src/SaabFiToken.sol) uses OpenZeppelin Contracts
5.6.1. The name is `SaabFi`, the symbol is `SAABFI` and the token uses 18 decimals.

- `ERC20` implements balances, transfers and allowances.
- `ERC20Capped` sets the cap at 1,000,000,000 SAABFI. Burning reduces
  `totalSupply()` permanently and leaves `cap()` unchanged.
- `ERC20Burnable` lets holders burn their own tokens. An approved spender can
  use `burnFrom` within its allowance.
- `ERC20Permit` supports [ERC-2612](https://eips.ethereum.org/EIPS/eip-2612)
  signed approvals with nonces and deadlines.

The constructor accepts one address, `initialHolder`. The
[Base mainnet deployment script](script/deploy/DeploySaabFiTokenMainnet.s.sol)
fixes that address to the Safe above and checks the chain, owner count and
signature threshold. The threshold must be at least two and no greater than
the owner count. These checks apply during deployment.

## Build and test

Install [Bun](https://bun.sh/) 1.3.14 and [Foundry](https://getfoundry.sh/)
with support for Solidity 0.8.36. From the root of a fresh clone, run

```sh
git submodule update --init --recursive
bun ci
bun run check
```

The checks run formatting, linting, compilation, contract size checks and tests.
They require no wallet or live RPC credentials. The test suite covers supply,
transfers, burns, permit expiry and replay, and the deployment checks.
Foundry runs 1,024 cases per fuzz test by default. To run 10,000 cases per
fuzz test, use `FOUNDRY_PROFILE=ci forge test`.

## Reproduce the deployment

The compiler is `0.8.36+commit.8a079791`. The build targets Cancun, enables
the optimizer with 500 runs, disables via-IR compilation and appends CBOR
metadata with an IPFS hash. Keep the paths, [remappings](remappings.txt) and
[dependency lockfile](bun.lock) unchanged.

After building, compare the creation bytecode and ABI-encoded initial holder
with the deployment transaction input. These commands run locally.

```sh
creation=$(forge inspect contracts/src/SaabFiToken.sol:SaabFiToken bytecode)
args=$(cast abi-encode 'constructor(address)' 0xbC338C6C5C246FC6114607d86B6F680b50fE91a9)
cast keccak "${creation}${args#0x}"
```

The expected deployment input hash is
`0x52d8f05ca6b851d61f9ea4edcda7f855bd6b315a2c35497b9a2460cf0e900279`.

The deployed runtime code hash is
`0xbf30f32fd6f0e1251eac984c90ea5b7b659f78ffc732aa06be77d49829e2344a`.
The constructor sets immutable values, so the compiler's runtime template
differs from the deployed code.

## Contributing

For a public change, describe the behavior and include a test when applicable.
Run `bun run check` before opening a pull request. For sensitive reports,
follow the [security policy](SECURITY.md).

## License

SaabFi Token uses [GPL-3.0-only](LICENSE). Dependencies retain their own licenses.
