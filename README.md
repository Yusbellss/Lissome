# BitShield - Parametric Insurance for Bitcoin Miners

BitShield is a decentralized insurance protocol built on the Stacks blockchain that provides automated, parametric insurance coverage for Bitcoin miners against hash rate drops and difficulty adjustments. The protocol uses oracle-driven data to automatically trigger payouts when predefined network conditions are met, eliminating the need for manual claim assessments.

## Overview

Bitcoin miners face significant operational risks from network volatility, including sudden hash rate drops and difficulty adjustments that can impact profitability. BitShield addresses these challenges by offering:

- **Parametric Coverage**: Automatic payouts based on objective network metrics
- **Oracle-Driven Triggers**: Real-time Bitcoin network data feeds
- **Decentralized Liquidity**: Community-funded insurance pools
- **Transparent Operations**: All transactions and claims are on-chain

## Key Features

### Parametric Insurance Policies
- Coverage amounts from 1 STX to 100,000 STX
- Policy durations from 1 week to 1 year
- Customizable hash rate and difficulty drop thresholds
- Automatic premium calculation based on risk factors

### Oracle Integration
- Multi-operator oracle system for network metrics
- Hash rate and difficulty data with confidence scoring
- 24-hour update windows with staleness protection
- Tamper-resistant data feeds

### Liquidity Pool Management
- Community-driven insurance funding
- LP token system for liquidity providers
- Automated risk-based premium collection
- Profit sharing for pool participants

### Anti-Manipulation Features
- 24-hour claim processing delays
- Multi-signature oracle operations
- Risk-adjusted premium calculations
- Transparent trigger mechanisms

## How It Works

### For Miners (Policy Holders)

1. **Create Policy**: Choose coverage amount, duration, and risk thresholds
2. **Pay Premium**: Calculated based on coverage parameters and current risk factors
3. **Monitor Coverage**: Track policy status and network conditions
4. **Submit Claims**: Automatic eligibility when trigger conditions are met
5. **Receive Payouts**: Direct STX transfers after processing delay

### For Liquidity Providers

1. **Add Liquidity**: Deposit STX to the insurance pool
2. **Earn Premiums**: Receive share of premium payments from policies
3. **Manage Risk**: Pool automatically diversifies across multiple policies
4. **Withdraw Funds**: Remove liquidity when not locked in active policies

### For Oracle Operators

1. **Data Feeds**: Provide reliable Bitcoin network metrics
2. **Consensus Mechanism**: Multi-operator validation for accuracy
3. **Update Frequency**: Regular data updates within 24-hour windows
4. **Quality Assurance**: Confidence scoring for data reliability

## Smart Contract Architecture

### Core Components

**Policy Management**
- Policy creation with customizable parameters
- Risk assessment and premium calculation
- Claim submission and validation
- Automated payout processing

**Oracle System**
- Hash rate monitoring (EH/s)
- Difficulty adjustment tracking
- Data freshness validation
- Confidence-weighted consensus

**Liquidity Pool**
- STX deposit and withdrawal mechanisms
- Share-based ownership tracking
- Risk-weighted fund allocation
- Reward distribution system

**Access Control**
- Owner-only administrative functions
- Oracle operator management
- Emergency pause capabilities
- Fee rate adjustments

### Security Features

**Anti-Manipulation**
- Claim processing delays prevent oracle manipulation
- Multiple oracle operators reduce single points of failure
- Risk-based premium adjustments discourage adverse selection
- Transparent trigger mechanisms ensure fairness

**Fund Protection**
- Pool liquidity checks before policy creation
- Locked funds tracking for active policies
- Protocol fee collection for sustainability
- Emergency pause functionality

## Contract Functions

### Public Functions

**Policy Management**
- `create-policy`: Create new insurance policy
- `submit-claim`: Submit claim when triggers are met
- `process-claim`: Process validated claims after delay

**Liquidity Management**
- `add-liquidity`: Deposit STX to insurance pool
- `remove-liquidity`: Withdraw STX from pool

**Oracle Operations**
- `update-oracle`: Update network metrics (operators only)
- `add-oracle-operator`: Add new oracle operator (owner only)

**Administration**
- `set-paused`: Emergency pause/unpause contract
- `set-protocol-fee`: Adjust protocol fee rates

### Read-Only Functions

- `get-policy`: Retrieve policy details
- `get-oracle-data`: Access current network metrics
- `get-pool-stats`: View pool statistics
- `get-lp-position`: Check liquidity provider position
- `is-authorized-oracle`: Verify oracle operator status
- `get-contract-status`: View contract configuration

## Risk Parameters

### Coverage Limits
- **Minimum Coverage**: 1 STX (1,000,000 microSTX)
- **Maximum Coverage**: 100,000 STX
- **Policy Duration**: 1 week to 1 year
- **Premium Rates**: 0.5% to 20% of coverage amount

### Trigger Thresholds
- **Hash Rate Drops**: Configurable threshold below current network hash rate
- **Difficulty Adjustments**: Percentage drop from policy start
- **Oracle Updates**: 24-hour maximum staleness window
- **Processing Delays**: 24-hour anti-manipulation period

## Economic Model

### Premium Calculation
Premiums are calculated based on multiple risk factors:
- Base rate: 5% annually
- Duration multiplier: Linear scaling by policy length
- Risk assessment: Hash rate and difficulty thresholds
- Market conditions: Current network stability

### Fee Structure
- **Protocol Fee**: 1% of payouts (adjustable by owner)
- **LP Rewards**: Remaining premium income after claims
- **Oracle Incentives**: Funded through protocol treasury
- **Gas Optimization**: Efficient batch processing

## Use Cases

### Mining Operation Protection
- **Large Mining Farms**: Hedge against network instability
- **Solo Miners**: Protection during market downturns
- **Mining Pools**: Risk management for participant protection
- **Equipment Financing**: Collateral protection for mining loans

### Investment Strategies
- **Yield Farming**: Liquidity provision for premium income
- **Portfolio Hedging**: Bitcoin exposure risk management
- **Arbitrage Opportunities**: Premium mispricing exploitation
- **Long-term Holdings**: Mining industry exposure without equipment

## Governance and Upgrades

### Decentralized Governance
While the initial version includes owner controls for bootstrap phase, the protocol is designed for eventual decentralized governance including:
- Parameter adjustment proposals
- Oracle operator elections
- Fee structure modifications
- Protocol upgrade decisions

### Future Enhancements
- Multi-asset support beyond STX
- Advanced risk modeling algorithms
- Integration with mining pool APIs
- Cross-chain oracle data sources
- Automated market makers for premiums

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks Blockchain
- **Language**: Clarity Smart Contracts
- **Token Standard**: STX native token
- **Oracle Standard**: Custom multi-operator consensus

### Performance Metrics
- **Policy Creation**: ~1 minute (Stacks block time)
- **Claim Processing**: 24-hour delay + 1 block confirmation
- **Oracle Updates**: Maximum 24-hour intervals
- **Gas Efficiency**: Optimized for cost-effective operations

